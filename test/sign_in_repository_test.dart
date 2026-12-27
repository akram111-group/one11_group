import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/auth/data/datasources/remote/auth_remote_datasource.dart';
import 'package:one11_group/features/auth/data/models/sign_in_request_model.dart';
import 'package:one11_group/features/auth/data/repositories/sign_in_repository_impl.dart';
import 'package:one11_group/features/auth/data/repositories/verification_repository_impl.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_credentials.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/features/auth/presentation/blocs/sign_in/sign_in_bloc.dart';
import 'package:one11_group/features/auth/presentation/blocs/verification/verification_bloc.dart';

class _Config implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

class _Adapter implements HttpClientAdapter {
  int status = 200;
  Object? body = {
    'message': 'Login successful.',
    'data': {'token': '1|test-token'},
  };
  final requests = <RequestOptions>[];
  final payloads = <Map<String, dynamic>>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    payloads.add(
      jsonDecode(utf8.decode(await stream!.expand((part) => part).toList()))
          as Map<String, dynamic>,
    );
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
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
  late AuthBloc auth;
  late TokenStorage storage;
  late SignInRepositoryImpl login;
  late VerificationRepositoryImpl verification;
  const email = EmailSignInCredentials(
    email: ' user@example.com ',
    password: ' Secret123 ',
  );
  const phone = PhoneSignInCredentials(
    callingCode: '+971',
    nationalNumber: '0501234567',
    password: ' Secret123 ',
  );
  const emailChallenge = SignInVerificationRequired(
    username: 'user@example.com',
  );
  const phoneChallenge = SignInVerificationRequired(
    username: '0501234567',
    areaCode: '971',
  );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    adapter = _Adapter();
    dio = Dio(
      BaseOptions(
        baseUrl: _Config().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(storage, auth, _Config().baseUrl));
    final remote = AuthRemoteDataSourceImpl(dio, _Config());
    login = SignInRepositoryImpl(remote);
    verification = VerificationRepositoryImpl(remote);
  });
  tearDown(() async {
    dio.close(force: true);
    await auth.close();
  });

  test(
    'email uses username, preserves password and omits areaCode/auth/cookies',
    () async {
      await auth.signIn(const SessionTokens(accessToken: 'old-test-session'));
      final result = await login.signIn(email);
      expect(
        result.getOrElse(() => fail('Expected tokens')),
        isA<SignInAuthenticated>(),
      );
      expect(adapter.payloads.single, {
        'username': 'user@example.com',
        'password': ' Secret123 ',
      });
      final request = adapter.requests.single;
      expect(request.uri.toString(), 'https://app111.mutant.ae/api/login');
      expect(request.method, 'POST');
      expect(request.contentType, startsWith('application/json'));
      expect(
        request.headers.keys.any(
          (key) => ['authorization', 'cookie'].contains(key.toLowerCase()),
        ),
        isFalse,
      );
      expect((await storage.read())!.accessToken, 'old-test-session');
    },
  );

  test(
    'phone sends exact camelCase areaCode without plus and preserves zeroes',
    () async {
      await login.signIn(phone);
      expect(adapter.payloads.single, {
        'username': '0501234567',
        'password': ' Secret123 ',
        'areaCode': '971',
      });
    },
  );

  for (final credentials in [email, phone]) {
    test(
      'unverified ${credentials.runtimeType} opens OTP without storing a session',
      () async {
        adapter.body = {
          'message': 'OTP has been sent to your email',
          'data': null,
        };
        final bloc = SignInBloc(signInRepository: login, session: auth);
        addTearDown(bloc.close);
        bloc.add(SignInRequested(credentials));
        await bloc.stream.firstWhere(
          (s) => s is SignInSuccessful || s is SignInFailure,
        );
        expect(bloc.state, isA<SignInSuccessful>());
        final challenge = bloc.state.data! as SignInVerificationRequired;
        expect(
          challenge.username,
          credentials is EmailSignInCredentials
              ? 'user@example.com'
              : '0501234567',
        );
        expect(
          challenge.areaCode,
          credentials is EmailSignInCredentials ? null : '971',
        );
        expect(await storage.read(), isNull);
        expect(auth.state, isNot(AuthStatus.authenticated));
      },
    );
  }

  test(
    'verified login stores the returned Sanctum token using shared authentication',
    () async {
      final bloc = SignInBloc(signInRepository: login, session: auth);
      addTearDown(bloc.close);
      bloc.add(SignInRequested(email));
      await bloc.stream.firstWhere(
        (s) => s is SignInSuccessful || s is SignInFailure,
      );
      expect(auth.state, AuthStatus.authenticated);
      expect((await storage.read())!.accessToken, '1|test-token');
      expect((await storage.read())!.refreshToken, isNull);
    },
  );

  for (final (status, body) in <(int, Map<String, dynamic>)>[
    (400, {'message': 'Credentials are invalid', 'data': null}),
    (
      400,
      {
        'message':
            'Your account status is unapprove. Please wait for the owner to approve your account.',
        'data': null,
      },
    ),
    (404, {'message': 'User Not Found.'}),
    (
      422,
      {
        'message': 'Check username',
        'errors': {
          'username': ['Check username'],
        },
      },
    ),
    (
      422,
      {
        'message': 'Check areaCode',
        'errors': {
          'areaCode': ['Check areaCode'],
        },
      },
    ),
    (
      422,
      {
        'message': 'Check password',
        'errors': {
          'password': ['Check password'],
        },
      },
    ),
    (429, {'message': 'Too many requests.'}),
    (500, {'message': 'Server Error'}),
  ]) {
    test('login $status ${body['message']} stays unauthenticated', () async {
      adapter.status = status;
      adapter.body = body;
      final result = await login.signIn(email);
      final failure =
          result.fold((failure) => failure, (_) => fail('Expected failure'))
              as ServerFailure;
      expect(failure.statusCode, status);
      expect(failure.message, body['message']);
      if (status == 422) expect(failure.fieldErrors, isNotEmpty);
      expect(await storage.read(), isNull);
    });
  }

  test(
    'Twilio unavailable response removes technical diagnostics and retains email guidance',
    () async {
      adapter.status = 400;
      adapter.body = {
        'message':
            'SMS OTP is currently unavailable. Please use your email address instead. Twilio error: private diagnostic',
        'data': 503,
      };
      final result = await login.signIn(phone);
      final failure =
          result.fold((value) => value, (_) => fail('Expected failure'))
              as ServerFailure;
      expect(failure.message, contains('email address instead'));
      expect(failure.message, isNot(contains('private diagnostic')));
    },
  );

  for (final credentials in [
    const EmailSignInCredentials(email: 'invalid', password: 'p'),
    const EmailSignInCredentials(email: '123456', password: 'p'),
    const PhoneSignInCredentials(
      callingCode: '',
      nationalNumber: '123456',
      password: 'p',
    ),
    const PhoneSignInCredentials(
      callingCode: '+971',
      nationalNumber: 'not-a-number',
      password: 'p',
    ),
  ]) {
    test(
      'invalid ${credentials.runtimeType} is rejected before sending a request',
      () async {
        expect((await login.signIn(credentials)).isLeft(), isTrue);
        expect(adapter.requests, isEmpty);
      },
    );
  }

  for (final data in [
    <String, dynamic>{},
    {'token': ''},
    {'token': 123},
    {'token': '  '},
  ]) {
    test('malformed token payload $data cannot authenticate', () async {
      adapter.body = {'message': 'Login successful.', 'data': data};
      expect((await login.signIn(email)).isLeft(), isTrue);
      expect(await storage.read(), isNull);
    });
  }

  for (final challenge in [emailChallenge, phoneChallenge]) {
    test(
      'verify ${challenge.isEmail} sends the original destination and six-digit code',
      () async {
        adapter.body = {
          'message': 'OTP verified successfully.',
          'data': {'token': '2|verified-token'},
        };
        final bloc = VerificationBloc(
          verificationRepository: verification,
          session: auth,
          challenge: challenge,
        );
        addTearDown(bloc.close);
        bloc.add(VerificationSubmitted('012345'));
        await bloc.stream.firstWhere(
          (s) => s is VerificationSuccessful || s is VerificationFailure,
        );
        expect(adapter.requests.single.uri.path, '/api/verify-otp');
        expect(adapter.requests.single.method, 'PUT');
        expect(adapter.payloads.single, {
          'username': challenge.username,
          'otp': '012345',
          if (challenge.areaCode != null) 'areaCode': challenge.areaCode,
        });
        expect((await storage.read())!.accessToken, '2|verified-token');
        expect(auth.state, AuthStatus.authenticated);
      },
    );

    test(
      'resend ${challenge.isEmail} omits password/code/type and never authenticates',
      () async {
        adapter.body = {
          'message': 'OTP has been sent to your email',
          'data': null,
        };
        final result = await verification.resend(challenge);
        expect(result.isRight(), isTrue);
        expect(adapter.requests.single.uri.path, '/api/resend-otp');
        expect(adapter.requests.single.method, 'PUT');
        expect(adapter.payloads.single, {
          'username': challenge.username,
          if (challenge.areaCode != null) 'areaCode': challenge.areaCode,
        });
        expect(await storage.read(), isNull);
      },
    );
  }

  test(
    'wrong/empty codes and missing mobile area code cannot authenticate',
    () async {
      for (final code in ['', '12', 'abcdef']) {
        expect(
          (await verification.verify(emailChallenge, code)).isLeft(),
          isTrue,
        );
      }
      expect(
        (await verification.resend(
          const SignInVerificationRequired(username: '123456'),
        )).isLeft(),
        isTrue,
      );
      expect(adapter.requests, isEmpty);
      adapter.status = 400;
      adapter.body = {'message': 'OTP does not match!', 'data': null};
      expect(
        (await verification.verify(emailChallenge, '012345')).isLeft(),
        isTrue,
      );
      expect(await storage.read(), isNull);
    },
  );

  test('verification without a token is never authenticated', () async {
    adapter.body = {'message': 'OTP verified successfully.', 'data': null};
    expect(
      (await verification.verify(emailChallenge, '012345')).isLeft(),
      isTrue,
    );
    expect(await storage.read(), isNull);
  });

  for (final resend in [false, true]) {
    for (final (status, message) in [
      (400, 'OTP is required.'),
      (400, 'User not found.'),
      (400, 'OTP does not match!'),
      (400, 'Email or mobile number is required.'),
      (429, 'Too many requests.'),
      (500, 'Server Error'),
    ]) {
      test(
        '${resend ? 'resend' : 'verify'} $status $message remains retryable without a session',
        () async {
          adapter.status = status;
          adapter.body = {'message': message, 'data': null};
          final bloc = VerificationBloc(
            verificationRepository: verification,
            session: auth,
            challenge: emailChallenge,
          );
          addTearDown(bloc.close);
          if (resend) {
            bloc.add(VerificationResendRequested());
            await bloc.stream.firstWhere(
              (s) => s is VerificationSuccessful || s is VerificationFailure,
            );
          } else {
            bloc.add(VerificationSubmitted('012345'));
            await bloc.stream.firstWhere(
              (s) => s is VerificationSuccessful || s is VerificationFailure,
            );
          }
          expect(bloc.state, isA<VerificationFailure>());
          expect((bloc.state.failure as ServerFailure).statusCode, status);
          expect(
            bloc.state.failure,
            isA<ServerFailure>().having(
              (value) => value.message,
              'message',
              message,
            ),
          );
          expect(await storage.read(), isNull);
          adapter.status = 200;
          adapter.body = resend
              ? {'message': 'OTP has been sent to your email', 'data': null}
              : {
                  'message': 'OTP verified successfully.',
                  'data': {'token': 'retry-token'},
                };
          if (resend) {
            bloc.add(VerificationResendRequested());
            await bloc.stream.firstWhere(
              (s) => s is VerificationSuccessful || s is VerificationFailure,
            );
            expect(await storage.read(), isNull);
          } else {
            bloc.add(VerificationSubmitted('012345'));
            await bloc.stream.firstWhere(
              (s) => s is VerificationSuccessful || s is VerificationFailure,
            );
            expect((await storage.read())!.accessToken, 'retry-token');
          }
          expect(bloc.state, isA<VerificationSuccessful>());
        },
      );
    }

    test(
      '${resend ? 'resend' : 'verify'} is public even with a saved session; 401 retains it',
      () async {
        await auth.signIn(const SessionTokens(accessToken: 'existing-session'));
        adapter.status = 401;
        adapter.body = {'message': 'Unauthenticated.'};
        if (resend) {
          await verification.resend(phoneChallenge);
        } else {
          await verification.verify(phoneChallenge, '012345');
        }
        final request = adapter.requests.single;
        expect(request.headers.containsKey('Authorization'), isFalse);
        expect(request.headers.containsKey('Cookie'), isFalse);
        expect(request.headers['Accept'], 'application/json');
        expect(request.contentType, contains('application/json'));
        expect(request.queryParameters, isEmpty);
        expect(adapter.payloads.single.containsKey('type'), isFalse);
        expect(adapter.payloads.single.containsKey('password'), isFalse);
        expect((await storage.read())!.accessToken, 'existing-session');
        expect(auth.state, AuthStatus.authenticated);
      },
    );

    test(
      '${resend ? 'resend' : 'verify'} rejects missing username and mobile calling code locally',
      () async {
        for (final challenge in [
          const SignInVerificationRequired(username: ''),
          const SignInVerificationRequired(username: '501234567'),
          const SignInVerificationRequired(username: '501234567', areaCode: ''),
          const SignInVerificationRequired(
            username: '501234567',
            areaCode: '+971',
          ),
        ]) {
          final result = resend
              ? await verification.resend(challenge)
              : await verification.verify(challenge, '012345');
          expect(result.isLeft(), isTrue);
        }
        expect(adapter.requests, isEmpty);
      },
    );
  }

  test(
    'resend SMS delivery failure retains email guidance and removes diagnostics',
    () async {
      adapter.status = 400;
      adapter.body = {
        'message':
            'SMS OTP is currently unavailable. Please use your email address instead. Twilio error: private diagnostic',
        'data': 503,
      };
      final result = await verification.resend(phoneChallenge);
      final failure =
          result.fold((value) => value, (_) => fail('Expected failure'))
              as ServerFailure;
      expect(failure.message, contains('email address instead'));
      expect(failure.message, isNot(contains('Twilio')));
      expect(failure.message, isNot(contains('private diagnostic')));
      expect(await storage.read(), isNull);
    },
  );

  test(
    'request diagnostics do not include passwords or verification codes',
    () {
      expect(
        const SignInRequestModel(
          username: 'user@example.com',
          password: 'Secret123',
        ).toString(),
        isNot(contains('Secret123')),
      );
      expect(
        const VerificationRequestModel(
          username: 'user@example.com',
          otp: '012345',
        ).toString(),
        isNot(contains('012345')),
      );
    },
  );
}
