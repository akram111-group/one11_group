import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/repositories/base_repository_impl.dart';
import 'package:one11_group/core/data/utils/network/api_error_mapper.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final Future<ResponseBody> Function(RequestOptions options) respond;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) => respond(options);
  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TokenStorage storage;
  late AuthBloc auth;
  late Dio dio;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    dio = Dio(BaseOptions(baseUrl: 'https://api.one11.test/v1/'))
      ..interceptors.add(
        AuthInterceptor(storage, auth, 'https://api.one11.test/v1/'),
      );
  });
  tearDown(() async {
    dio.close();
    await auth.close();
  });

  test(
    'tokens are stored securely and restore an authenticated session',
    () async {
      await auth.signIn(
        const SessionTokens(accessToken: 'access', refreshToken: 'refresh'),
      );
      final restored = AuthBloc(storage: storage);
      addTearDown(restored.close);
      await restored.restore();
      expect(restored.state, AuthStatus.authenticated);
      expect((await storage.read())?.refreshToken, 'refresh');
      await auth.signOut();
      expect(await storage.read(), isNull);
      expect(auth.state, AuthStatus.unauthenticated);
    },
  );

  test('concurrent session mutations retain the latest sign-in', () async {
    await Future.wait([
      auth.signIn(const SessionTokens(accessToken: 'first')),
      auth.signOut(),
      auth.signIn(const SessionTokens(accessToken: 'latest')),
    ]);
    expect((await storage.read())?.accessToken, 'latest');
    expect(auth.state, AuthStatus.authenticated);
  });

  test('corrupt stored session is removed without crashing startup', () async {
    FlutterSecureStorage.setMockInitialValues({
      'one11_session_tokens': '{broken',
    });
    await auth.restore();
    expect(auth.state, AuthStatus.unauthenticated);
    expect(await storage.read(), isNull);
  });

  test('expired tokens cannot authenticate protected requests', () async {
    await storage.save(
      SessionTokens(
        accessToken: 'expired',
        accessExpiresAt: DateTime.utc(2000),
      ),
    );
    await auth.restore();
    expect(auth.state, AuthStatus.unauthenticated);
    var called = false;
    dio.httpClientAdapter = _Adapter((_) async {
      called = true;
      return ResponseBody.fromString('{}', 200);
    });
    await expectLater(
      dio.get<void>(
        'private',
        options: Options(extra: {AuthInterceptor.requiresAuth: true}),
      ),
      throwsA(isA<DioException>()),
    );
    expect(called, isFalse);
  });

  test('automatic credentials stay within the API origin and path', () async {
    await auth.signIn(const SessionTokens(accessToken: 'access'));
    final headers = <Object?>[];
    dio.httpClientAdapter = _Adapter((options) async {
      headers.add(options.headers['Authorization']);
      return ResponseBody.fromString('{}', 200);
    });
    await dio.get<void>('users');
    await dio.get<void>('https://external.test/v1/users');
    await dio.get<void>('https://api.one11.test/v10/users');
    await dio.get<void>('https://api.one11.test:444/v1/users');
    await dio.get<void>(
      'public',
      options: Options(extra: {AuthInterceptor.skipAuth: true}),
    );
    expect(headers, ['Bearer access', null, null, null, null]);
  });

  test('401 clears the matching session; 403 retains it', () async {
    await auth.signIn(const SessionTokens(accessToken: 'access'));
    dio.httpClientAdapter = _Adapter(
      (_) async => ResponseBody.fromString('{}', 403),
    );
    await expectLater(dio.get<void>('private'), throwsA(isA<DioException>()));
    expect(auth.state, AuthStatus.authenticated);
    dio.httpClientAdapter = _Adapter(
      (_) async => ResponseBody.fromString('{}', 401),
    );
    await expectLater(dio.get<void>('private'), throwsA(isA<DioException>()));
    expect(auth.state, AuthStatus.unauthenticated);
    expect(await storage.read(), isNull);
  });

  test('late unauthorized response cannot clear a newer login', () async {
    await auth.signIn(const SessionTokens(accessToken: 'old'));
    final sent = Completer<void>();
    final response = Completer<ResponseBody>();
    dio.httpClientAdapter = _Adapter((_) {
      sent.complete();
      return response.future;
    });
    final request = dio.get<void>('private');
    final assertion = expectLater(request, throwsA(isA<DioException>()));
    await sent.future;
    await auth.signIn(const SessionTokens(accessToken: 'new'));
    response.complete(ResponseBody.fromString('{}', 401));
    await assertion;
    expect((await storage.read())?.accessToken, 'new');
    expect(auth.state, AuthStatus.authenticated);
  });

  test(
    'repository maps HTTP validation errors and preserves server detail',
    () async {
      final options = RequestOptions(path: '/form');
      final result = await BaseRepositoryImpl().request<void>(() async {
        throw DioException.badResponse(
          statusCode: 422,
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 422,
            data: {
              'errors': {
                'email': ['Already registered'],
              },
            },
          ),
        );
      });
      result.fold(
        (failure) => expect(
          failure,
          const ServerFailure(
            errorCode: ServerErrorCode.wrongInput,
            statusCode: 422,
            message: 'Already registered',
            fieldErrors: {
              'email': ['Already registered'],
            },
          ),
        ),
        (_) => fail('Expected a typed failure'),
      );
    },
  );

  test('timeouts, cancellation, and connectivity map to distinct failures', () {
    for (final (type, expected) in [
      (DioExceptionType.receiveTimeout, ServerErrorCode.timeout),
      (DioExceptionType.connectionError, ServerErrorCode.noInternetConnection),
      (DioExceptionType.cancel, ServerErrorCode.cancelled),
    ]) {
      expect(
        ApiErrorMapper.fromDio(
          DioException(
            requestOptions: RequestOptions(path: '/'),
            type: type,
          ),
        ).errorCode,
        expected,
      );
    }
  });

  test(
    'programming errors are visible instead of becoming server failures',
    () async {
      await expectLater(
        BaseRepositoryImpl().request<void>(() async => throw StateError('bug')),
        throwsStateError,
      );
    },
  );
  test('empty persisted access tokens never authenticate a session', () async {
    await storage.save(const SessionTokens(accessToken: ''));
    await auth.restore();
    expect(auth.state, AuthStatus.unauthenticated);
    expect(await storage.read(), isNull);
  });
}
