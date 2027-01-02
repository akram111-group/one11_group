import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/auth/data/services/biometric_login_service.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import '../integration_test/fixtures/biometric_fixture.dart';
import '../integration_test/fixtures/account_fixture.dart';

class _Counter implements HttpClientAdapter {
  int calls = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      '{}',
      200,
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
  late BiometricFixtureSecureStorage secured;
  late TokenStorage storage;
  late AuthBloc auth;
  late AccountDesignFixture account;
  late BiometricFixtureAuthenticator device;
  late BiometricLoginService service;
  const tokens = SessionTokens(accessToken: 'biometric-fixture-token');
  setUp(() async {
    secured = BiometricFixtureSecureStorage();
    storage = TokenStorage(secured);
    auth = AuthBloc(storage: storage);
    await auth.signIn(tokens);
    account = AccountDesignFixture();
    device = BiometricFixtureAuthenticator();
    service = BiometricLoginService(storage, device, auth, account);
  });
  tearDown(() async {
    await auth.close();
  });
  Future<void> enableAndRestart() async {
    expect(await service.enable('Enable'), BiometricLoginResult.success);
    await auth.close();
    storage = TokenStorage(secured);
    auth = AuthBloc(storage: storage);
    service = BiometricLoginService(storage, device, auth, account);
    await auth.restore();
  }

  test(
    'opt-in requires native biometrics, binds fresh account, stores no password',
    () async {
      expect(await service.isEnabled(), isFalse);
      expect(await service.enable('Enable'), BiometricLoginResult.success);
      expect(device.prompts, 1);
      expect(device.biometricOnlyRequested, isTrue);
      expect(account.loads, 1);
      expect(await service.isEnabled(), isTrue);
      final saved = jsonDecode(secured.values['one11_session_tokens']!) as Map;
      expect(saved['biometricUserId'], 101);
      expect(saved.containsKey('password'), isFalse);
      expect(
        saved.keys.toSet(),
        containsAll(['access_token', 'biometricUserId']),
      );
    },
  );
  test(
    'cold start locks the enrolled token and guards cannot restore it',
    () async {
      await enableAndRestart();
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await storage.read(), isNull);
      await auth.restore();
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await service.canLogin(), isTrue);
    },
  );
  test('no protected HTTP request is sent before biometric unlock', () async {
    await enableAndRestart();
    final adapter = _Counter();
    final dio = Dio(BaseOptions(baseUrl: 'https://one11.test/api/'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(storage, auth, 'https://one11.test/api/'),
      );
    addTearDown(() => dio.close(force: true));
    await expectLater(
      dio.get(
        'profile',
        options: Options(extra: {AuthInterceptor.requiresAuth: true}),
      ),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 0);
    expect(await storage.read(), isNull);
  });
  test(
    'Face ID unlock verifies the server profile before reporting success',
    () async {
      await enableAndRestart();
      final before = account.loads;
      expect(await service.login('Sign in'), BiometricLoginResult.success);
      expect(account.loads, before + 1);
      expect(auth.state, AuthStatus.authenticated);
      expect((await storage.read())!.accessToken, tokens.accessToken);
    },
  );
  test('no opt-in or no token cannot enable biometric login', () async {
    expect(await service.login('Sign in'), BiometricLoginResult.invalidSession);
    await auth.signOut();
    expect(await service.enable('Enable'), BiometricLoginResult.invalidSession);
    expect(device.prompts, 0);
    expect(await service.canLogin(), isFalse);
  });
  test(
    'restored unenrolled session still auto-authenticates but enable requires password session',
    () async {
      await auth.close();
      storage = TokenStorage(secured);
      auth = AuthBloc(storage: storage);
      await auth.restore();
      service = BiometricLoginService(storage, device, auth, account);
      expect(auth.state, AuthStatus.authenticated);
      expect(
        await service.enable('Enable'),
        BiometricLoginResult.invalidSession,
      );
    },
  );
  test(
    'cancelled prompt leaves session locked and does not call profile',
    () async {
      await enableAndRestart();
      device.result = false;
      final before = account.loads;
      expect(await service.login('Sign in'), BiometricLoginResult.cancelled);
      expect(account.loads, before);
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await storage.read(), isNull);
    },
  );
  test('missing hardware/enrollment cannot enable or unlock', () async {
    device.types = [];
    expect(await service.enable('Enable'), BiometricLoginResult.unavailable);
    expect(await service.isEnabled(), isFalse);
    expect(device.prompts, 0);
  });
  for (final code in [
    LocalAuthExceptionCode.userCanceled,
    LocalAuthExceptionCode.systemCanceled,
    LocalAuthExceptionCode.temporaryLockout,
    LocalAuthExceptionCode.biometricLockout,
    LocalAuthExceptionCode.noBiometricHardware,
    LocalAuthExceptionCode.noBiometricsEnrolled,
  ]) {
    test('handles native result $code without opening the session', () async {
      await enableAndRestart();
      device.error = LocalAuthException(code: code);
      final result = await service.login('Sign in');
      expect(result, switch (code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled => BiometricLoginResult.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          BiometricLoginResult.lockedOut,
        _ => BiometricLoginResult.unavailable,
      });
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await storage.read(), isNull);
    });
  }
  test(
    'missing plugin is unavailable rather than an unhandled failure',
    () async {
      await enableAndRestart();
      device.error = MissingPluginException();
      expect(await service.login('Sign in'), BiometricLoginResult.unavailable);
    },
  );
  test(
    'server failure after local authentication re-locks the saved token',
    () async {
      await enableAndRestart();
      account.loadFailure = const ServerFailure(
        errorCode: ServerErrorCode.noInternetConnection,
      );
      expect(await service.login('Sign in'), BiometricLoginResult.failed);
      expect(auth.state, AuthStatus.unauthenticated);
      expect(await storage.read(), isNull);
      expect(await service.isEnabled(), isTrue);
    },
  );
  test('wrong returned account never opens private access', () async {
    await enableAndRestart();
    account.overview = const AccountOverview(
      name: 'Other',
      email: 'other@example.com',
      userId: 202,
    );
    expect(await service.login('Sign in'), BiometricLoginResult.failed);
    expect(auth.state, AuthStatus.unauthenticated);
    expect(await storage.read(), isNull);
  });
  test(
    'token/account switch while prompt is open cannot unlock the replacement',
    () async {
      await enableAndRestart();
      final wait = Completer<void>();
      device.pending = wait.future;
      device.promptStarted = Completer<void>();
      final request = service.login('Sign in');
      await device.promptStarted!.future;
      await auth.signIn(const SessionTokens(accessToken: 'replacement-token'));
      wait.complete();
      expect(await request, BiometricLoginResult.invalidSession);
      expect((await storage.read())!.accessToken, 'replacement-token');
      expect(await service.isEnabled(), isFalse);
    },
  );
  test(
    'sign-out during prompt invalidates it and removes enrollment',
    () async {
      await enableAndRestart();
      final wait = Completer<void>();
      device.pending = wait.future;
      device.promptStarted = Completer<void>();
      final request = service.login('Sign in');
      await device.promptStarted!.future;
      await auth.signOut();
      wait.complete();
      expect(await request, BiometricLoginResult.invalidSession);
      expect(await service.isEnabled(), isFalse);
      expect(secured.values, isEmpty);
    },
  );
  test(
    'disable preserves the current token and removes next-launch biometric gating',
    () async {
      await service.enable('Enable');
      expect(await service.disable(), BiometricLoginResult.success);
      await auth.close();
      storage = TokenStorage(secured);
      auth = AuthBloc(storage: storage);
      await auth.restore();
      expect(auth.state, AuthStatus.authenticated);
      expect((await storage.read())!.accessToken, tokens.accessToken);
    },
  );
  test('storage write failure cannot show enrollment as enabled', () async {
    secured.failWrite = true;
    expect(await service.enable('Enable'), BiometricLoginResult.failed);
    expect(await service.isEnabled(), isFalse);
  });
  test(
    'offline profile validation cannot enroll and does not show a native prompt',
    () async {
      account.loadFailure = const ServerFailure(
        errorCode: ServerErrorCode.noInternetConnection,
      );
      expect(await service.enable('Enable'), BiometricLoginResult.failed);
      expect(await service.isEnabled(), isFalse);
      expect(device.prompts, 0);
      expect(auth.state, AuthStatus.authenticated);
    },
  );
  test('invalid biometric metadata fails closed', () async {
    final data = tokens.toJson()..['biometricUserId'] = 'wrong';
    secured.values['one11_session_tokens'] = jsonEncode(data);
    expect(await storage.read(), isNull);
    expect(secured.values, isEmpty);
  });
  test('expired saved token cannot be used for Face ID', () async {
    final data = tokens.toJson()
      ..['biometricUserId'] = 101
      ..['access_expires_at'] = DateTime.utc(2000).toIso8601String();
    secured.values['one11_session_tokens'] = jsonEncode(data);
    expect(await service.canLogin(), isFalse);
    expect(await service.login('Sign in'), BiometricLoginResult.invalidSession);
  });
  test('duplicate taps open only one system prompt', () async {
    await enableAndRestart();
    final wait = Completer<void>();
    device.pending = wait.future;
    device.promptStarted = Completer<void>();
    final request = service.login('Sign in');
    await device.promptStarted!.future;
    expect(await service.login('Sign in'), BiometricLoginResult.cancelled);
    expect(device.prompts, 2);
    wait.complete();
    expect(await request, BiometricLoginResult.success);
  });
}
