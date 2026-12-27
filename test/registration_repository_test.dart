import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/auth/data/datasources/remote/auth_remote_datasource.dart';
import 'package:one11_group/features/auth/data/repositories/registration_repository_impl.dart';
import 'package:one11_group/features/auth/domain/entities/registration_details.dart';
import 'package:one11_group/features/auth/domain/entities/registration_result.dart';
import 'package:one11_group/features/auth/presentation/blocs/create_account/create_account_bloc.dart';
import 'package:one11_group/features/auth/presentation/ui-models/create_account_input.dart';

class _Configuration implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

final class _ImageFile extends PlatformFile {
  final bytes = Uint8List.fromList([1, 2, 3]);
  @override
  String get name => 'face.jpg';
  @override
  Uri get uri => Uri.dataFromBytes(bytes);
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int lengthSync() => bytes.length;
  @override
  Future<int> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

final class _UnreadableImage extends _ImageFile {
  @override
  Future<int> length() async => throw Exception('Temporary image was removed');
}

/// No socket is opened: exercise the real Retrofit/multipart/interceptor stack.
class _Adapter implements HttpClientAdapter {
  int status = 200;
  Object? body = {
    'message': 'Account has been created successfuly!',
    'data': null,
  };
  final headers = <String, List<String>>{};
  RequestOptions? request;
  String wireBody = '';
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    request = options;
    if (requestStream != null) {
      wireBody = latin1.decode(
        await requestStream.expand((chunk) => chunk).toList(),
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Adapter adapter;
  late Dio dio;
  late TokenStorage storage;
  late AuthBloc auth;
  late RegistrationRepositoryImpl repository;

  RegistrationDetails details({String? nationality, PlatformFile? image}) =>
      RegistrationDetails(
        firstName: '  Sample  ',
        lastName: '  Client  ',
        dateOfBirth: DateTime(1990, 1, 31, 23, 30),
        callingCode: '+971',
        nationalNumber: '0501234567',
        email: '  client@example.com  ',
        password: ' Secret123 ',
        passwordConfirmation: ' Secret123 ',
        acceptedTerms: true,
        nationality: nationality,
        profileImage: image,
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    adapter = _Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: _Configuration().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(storage, auth, _Configuration().baseUrl),
    );
    repository = RegistrationRepositoryImpl(
      AuthRemoteDataSourceImpl(dio, _Configuration()),
    );
  });

  tearDown(() async {
    dio.close(force: true);
    await auth.close();
  });

  test(
    'public multipart POST uses exact wire names and never attaches a session',
    () async {
      await auth.signIn(
        const SessionTokens(accessToken: 'existing-test-token'),
      );
      final result = await repository.register(details());
      expect(
        result.getOrElse(() => fail('Expected created account')),
        isA<RegistrationCreated>(),
      );
      final request = adapter.request!;
      expect(request.uri.toString(), 'https://app111.mutant.ae/api/register');
      expect(request.method, 'POST');
      expect(
        request.headers.keys.any((key) => key.toLowerCase() == 'authorization'),
        isFalse,
      );
      expect(request.headers['Accept'], 'application/json');
      expect(request.contentType, startsWith('multipart/form-data; boundary='));
      expect(Map.fromEntries((request.data as FormData).fields), {
        'name': 'Sample',
        'lastName': 'Client',
        'email': 'client@example.com',
        'areaCode': '971',
        'mobile': '0501234567',
        'dob': '1990-01-31',
        'password': ' Secret123 ',
        'password_confirmation': ' Secret123 ',
      });
      expect(adapter.wireBody, contains('name="password_confirmation"'));
      expect((await storage.read())!.accessToken, 'existing-test-token');
    },
  );

  test(
    'optional nationality and profile image are sent only when supplied',
    () async {
      final result = await repository.register(
        details(nationality: 'Emirati', image: _ImageFile()),
      );
      expect(result.isRight(), isTrue);
      expect(
        Map.fromEntries(
          (adapter.request!.data as FormData).fields,
        )['nationality'],
        'Emirati',
      );
      expect(
        adapter.wireBody,
        contains('name="profileImage"; filename="face.jpg"'),
      );
      expect(await storage.read(), isNull);
    },
  );

  test('unreadable optional image is a failure before any request', () async {
    final result = await repository.register(
      details(image: _UnreadableImage()),
    );
    expect(result.isLeft(), isTrue);
    expect(adapter.calls, 0);
  });

  final fieldCases = <String, Map<String, List<String>>>{
    'missing required fields': {
      for (final key in [
        'name',
        'lastName',
        'email',
        'areaCode',
        'mobile',
        'dob',
        'password',
        'password_confirmation',
      ])
        key: ['This field is required.'],
    },
    'existing email': {
      'email': ['The email has already been taken.'],
    },
    'existing mobile': {
      'mobile': ['The mobile has already been taken.'],
    },
    'weak password': {
      'password': ['The password format is invalid.'],
    },
    'confirmation mismatch': {
      'password_confirmation': ['The password confirmation does not match.'],
    },
  };
  for (final entry in fieldCases.entries) {
    test(
      '422 ${entry.key} retains all field errors without authenticating',
      () async {
        adapter.status = 422;
        adapter.body = {
          'message': entry.value.values.first.first,
          'errors': entry.value,
        };
        final result = await repository.register(details());
        final failure =
            result.fold((value) => value, (_) => fail('Expected failure'))
                as ServerFailure;
        expect(failure.errorCode, ServerErrorCode.wrongInput);
        expect(failure.fieldErrors, entry.value);
        expect(await storage.read(), isNull);
        expect(auth.state, isNot(AuthStatus.authenticated));
      },
    );
  }

  test(
    '400 transaction exceptions use generic failure instead of leaking internals',
    () async {
      adapter.status = 400;
      adapter.body = {
        'message': 'Error: SQL notification configuration failure',
        'data': null,
      };
      final result = await repository.register(details());
      final failure =
          result.fold((value) => value, (_) => fail('Expected failure'))
              as ServerFailure;
      expect(failure.statusCode, 400);
      expect(failure.message, isNull);
      expect(failure.errorCode, ServerErrorCode.serverError);
      expect(adapter.calls, 1);
    },
  );

  test(
    '429 respects Retry-After and blocks duplicate POSTs for at least a minute',
    () async {
      adapter.status = 429;
      adapter.headers['retry-after'] = ['90'];
      adapter.body = {
        'message': 'Too many registration attempts. Please try again later.',
      };
      final bloc = CreateAccountBloc(
        registrationRepository: repository,
        session: auth,
      );
      addTearDown(bloc.close);
      bloc.add(CreateAccountRequested(details()));
      await bloc.stream.firstWhere(
        (s) => s is CreateAccountSuccessful || s is CreateAccountFailure,
      );
      expect(bloc.state, isA<CreateAccountFailure>());
      expect(
        (bloc.state.failure as ServerFailure).retryAfter,
        const Duration(seconds: 90),
      );
      expect(
        bloc.retryAt!.difference(DateTime.now()).inSeconds,
        greaterThanOrEqualTo(89),
      );
      final failure = bloc.state;
      bloc.add(CreateAccountRequested(details()));
      await pumpEventQueue();
      expect(bloc.state, same(failure));
      expect(adapter.calls, 1);
    },
  );

  test('a short Retry-After still waits the documented minute', () async {
    adapter.status = 429;
    adapter.headers['retry-after'] = ['5'];
    final bloc = CreateAccountBloc(
      registrationRepository: repository,
      session: auth,
    );
    addTearDown(bloc.close);
    bloc.add(CreateAccountRequested(details()));
    await bloc.stream.firstWhere(
      (s) => s is CreateAccountSuccessful || s is CreateAccountFailure,
    );
    expect(
      bloc.retryAt!.difference(DateTime.now()).inSeconds,
      greaterThanOrEqualTo(59),
    );
    final failure = bloc.state;
    bloc.add(CreateAccountRequested(details()));
    await pumpEventQueue();
    expect(bloc.state, same(failure));
    expect(adapter.calls, 1);
  });

  test('a public registration 401 cannot expire an existing session', () async {
    await auth.signIn(const SessionTokens(accessToken: 'existing-test-token'));
    adapter.status = 401;
    adapter.body = {'message': 'Unauthenticated.'};
    final result = await repository.register(details());
    expect(result.isLeft(), isTrue);
    expect((await storage.read())!.accessToken, 'existing-test-token');
    expect(auth.state, AuthStatus.authenticated);
  });

  for (final body in [
    null,
    <String, dynamic>{},
    {'message': ''},
    {
      'message': 'Invalid',
      'errors': {
        'email': ['Invalid email.'],
      },
    },
    'invalid JSON shape',
  ]) {
    test(
      'invalid success envelope $body cannot create an account outcome',
      () async {
        adapter.body = body;
        final result = await repository.register(details());
        expect(result.isLeft(), isTrue);
        expect(await storage.read(), isNull);
      },
    );
  }

  test(
    'form enforces separate names, DOB, password policy and confirmation',
    () {
      final group = CreateAccountInputForm.formElements(
        const CreateAccountInput(),
      );
      final form = CreateAccountInputForm(group, null);
      addTearDown(group.dispose);
      expect(form.form.valid, isFalse);
      for (final password in [
        'password123',
        'PASSWORD123',
        'PasswordOnly',
        'A1short',
        'Aa1' * 34,
      ]) {
        form.passwordControl.updateValue(password);
        expect(form.passwordControl.valid, isFalse, reason: password);
      }
      form.passwordControl.updateValue(' Valid123 ');
      form.confirmPasswordControl.updateValue(' Valid123');
      expect(form.confirmPasswordControl.hasError('mustMatch'), isTrue);
      form.confirmPasswordControl.updateValue(' Valid123 ');
      expect(form.passwordControl.valid, isTrue);
      expect(form.confirmPasswordControl.valid, isTrue);
      form.phoneControl.updateValue('1');
      expect(form.phoneControl.valid, isTrue);
    },
  );
}
