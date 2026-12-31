import 'dart:async';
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
import 'package:one11_group/features/account/data/datasources/profile_remote_datasource.dart';
import 'package:one11_group/features/account/data/repositories/account_security_repository_impl.dart';
import 'package:one11_group/features/account/domain/entities/password_change.dart';
import 'package:one11_group/features/account/domain/entities/pin_reset_token.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';

class SecurityConfig implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

class SecurityAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  Object? response;
  bool pinConfigured = true;
  Completer<void>? pending;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    if (pending != null) await pending!.future;
    return ResponseBody.fromString(
      jsonEncode(
        response ??
            (o.path == 'profile'
                ? {
                    'message': '',
                    'data': {
                      'id': 101,
                      'pin': pinConfigured ? 'fixture-presence-only' : null,
                    },
                  }
                : {'message': 'Success', 'data': null}),
      ),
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
  late SecurityAdapter adapter;
  late AuthBloc auth;
  late TokenStorage storage;
  late Dio dio;
  late AccountSecurityRepositoryImpl repository;
  final tokenValue = List.filled(60, 'A').join();
  PasswordChange password() => PasswordChange(
    current: ' OldPass123 ',
    password: 'NewPass123',
    confirmation: 'NewPass123',
  );
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(
      const SessionTokens(accessToken: 'security-fixture-session'),
    );
    adapter = SecurityAdapter();
    dio = Dio(
      BaseOptions(
        baseUrl: SecurityConfig().baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(storage, auth, SecurityConfig().baseUrl),
    );
    repository = AccountSecurityRepositoryImpl(
      ProfileRemoteDataSource(dio, SecurityConfig()),
      auth,
    );
  });
  tearDown(() async {
    dio.close(force: true);
    await auth.close();
  });
  test(
    'own password request preserves values and never sends target ID or cookies',
    () async {
      expect((await repository.changePassword(password())).isRight(), isTrue);
      final r = adapter.requests.single;
      expect(r.uri.toString(), 'https://app111.mutant.ae/api/change-password');
      expect(r.method, 'PUT');
      expect(r.data, {
        'old_password': ' OldPass123 ',
        'password': 'NewPass123',
        'password_confirmation': 'NewPass123',
      });
      expect(r.headers['Authorization'], 'Bearer security-fixture-session');
      expect(r.headers['Accept'], 'application/json');
      expect(r.headers['Cookie'], isNull);
      expect(r.queryParameters, isEmpty);
      expect((await storage.read())!.accessToken, 'security-fixture-session');
    },
  );
  test(
    'change PIN keeps leading zeroes and confirms configured state',
    () async {
      final result = await repository.changePin(
        SafetyBoxPin('0123'),
        SafetyBoxPin('0042'),
      );
      expect(
        result.getOrElse(() => fail('Expected PIN status')),
        SafetyBoxPinStatus.configured,
      );
      expect(adapter.requests.map((r) => r.path), ['change-pin', 'profile']);
      expect(adapter.requests.first.method, 'POST');
      expect(adapter.requests.first.data, {
        'old_pin': '0123',
        'new_pin': '0042',
      });
    },
  );
  test(
    'reset confirmation always includes token and confirms own PIN is cleared',
    () async {
      adapter.pinConfigured = false;
      expect(
        (await repository.confirmPinReset(PinResetToken(tokenValue))).isRight(),
        isTrue,
      );
      expect(adapter.requests.first.method, 'GET');
      expect(adapter.requests.first.path, 'verify-pin-reset');
      expect(
        adapter.requests.first.extra[AuthInterceptor.expectedRevision],
        auth.revision,
      );
      expect(adapter.requests.first.queryParameters, {'token': tokenValue});
      expect(adapter.requests.first.data, isNull);
      expect(adapter.requests.last.path, 'profile');
      expect(
        adapter.requests.first.headers['Authorization'],
        'Bearer security-fixture-session',
      );
    },
  );
  test(
    'server success with own PIN still configured cannot report successful reset',
    () async {
      expect(
        (await repository.confirmPinReset(PinResetToken(tokenValue))).isLeft(),
        isTrue,
      );
    },
  );
  test('server success with PIN absent cannot confirm PIN change', () async {
    adapter.pinConfigured = false;
    expect(
      (await repository.changePin(
        SafetyBoxPin('0123'),
        SafetyBoxPin('0042'),
      )).isLeft(),
      isTrue,
    );
  });
  for (final method in ['password', 'pin', 'reset']) {
    for (final status in [400, 401, 403, 422, 429, 500]) {
      test('$method handles HTTP $status without pretending success', () async {
        adapter.status = status;
        adapter.response = status == 400 && method == 'reset'
            ? {'error': 'Invalid verification token.'}
            : {
                'message': 'Rejected',
                if (status == 422)
                  'errors': {
                    'password': ['Invalid password'],
                  },
              };
        final result = switch (method) {
          'password' => await repository.changePassword(password()),
          'pin' => await repository.changePin(
            SafetyBoxPin('0123'),
            SafetyBoxPin('0042'),
          ),
          _ => await repository.confirmPinReset(PinResetToken(tokenValue)),
        };
        final failure =
            result.fold((f) => f, (_) => fail('Expected failure'))
                as ServerFailure;
        expect(failure.statusCode, status);
        expect(adapter.requests.length, 1);
        if (status == 400 && method == 'reset') {
          expect(failure.message, 'Invalid verification token.');
        }
        if (status == 401) expect(await storage.read(), isNull);
        if (status == 403) expect(auth.state, AuthStatus.authenticated);
        if (status == 500) expect(failure.message, isNull);
      });
    }
  }
  test('unauthenticated requests never reach transport', () async {
    await auth.signOut();
    expect((await repository.changePassword(password())).isLeft(), isTrue);
    expect(
      (await repository.changePin(
        SafetyBoxPin('0123'),
        SafetyBoxPin('0042'),
      )).isLeft(),
      isTrue,
    );
    expect(
      (await repository.confirmPinReset(PinResetToken(tokenValue))).isLeft(),
      isTrue,
    );
    expect(adapter.requests, isEmpty);
  });
  test(
    'session replacement cancels reset and prevents follow-up profile read',
    () async {
      adapter.pending = Completer<void>();
      final pending = repository.confirmPinReset(PinResetToken(tokenValue));
      await Future<void>.delayed(Duration.zero);
      await auth.signIn(
        const SessionTokens(accessToken: 'replacement-fixture'),
      );
      adapter.pending!.complete();
      final result = await pending;
      expect(
        result.fold((f) => f, (_) => fail('Expected cancellation')),
        const ServerFailure(errorCode: ServerErrorCode.cancelled),
      );
      expect(adapter.requests.where((r) => r.path == 'profile'), isEmpty);
    },
  );
  for (final body in [
    <String, dynamic>{},
    {'message': '', 'data': null},
    {
      'message': 'Success',
      'data': {'unexpected': true},
    },
    {'message': 'Success', 'error': 'Failed', 'data': null},
  ]) {
    test('invalid security response cannot succeed: $body', () async {
      adapter.response = body;
      expect((await repository.changePassword(password())).isLeft(), isTrue);
    });
  }
  test(
    'secret value objects redact diagnostics and reject malformed input',
    () {
      expect(password().toString(), isNot(contains('NewPass123')));
      expect(PinResetToken(tokenValue).toString(), isNot(contains(tokenValue)));
      expect(() => PinResetToken(''), throwsArgumentError);
      expect(() => PinResetToken('undefined'), throwsArgumentError);
      expect(
        () => PasswordChange(
          current: 'old',
          password: 'weak',
          confirmation: 'weak',
        ),
        throwsArgumentError,
      );
      expect(
        () => PasswordChange(
          current: 'OldPass123',
          password: 'NewPass123',
          confirmation: 'different',
        ),
        throwsArgumentError,
      );
    },
  );
  test('only own origin reset links and explicit app links are accepted', () {
    final base = Uri.parse(SecurityConfig().baseUrl);
    for (final input in [
      'https://app111.mutant.ae/portal/profile?token=$tokenValue',
      'https://app111.mutant.ae/portal/profile/?token=$tokenValue',
      'one11group://pin-reset?token=$tokenValue',
    ]) {
      expect(PinResetToken.fromLink(Uri.parse(input), base)!.value, tokenValue);
    }
    for (final input in [
      '',
      tokenValue,
      'https:invalid',
      'https://other.test/portal/profile?token=$tokenValue',
      'http://app111.mutant.ae/portal/profile?token=$tokenValue',
      'https://app111.mutant.ae/api/verify-pin-reset?token=$tokenValue',
      'https://app111.mutant.ae/portal/profile',
      'https://app111.mutant.ae/portal/profile/',
      'https://app111.mutant.ae/portal/profile//?token=$tokenValue',
      'https://app111.mutant.ae/portal/profile/?token=$tokenValue&token=$tokenValue',
      'https://app.111group.ae/portal/profile/?token=$tokenValue',
      'https://app111.mutant.ae/portal/profile?token=',
      'https://app111.mutant.ae/portal/profile?token=$tokenValue&token=$tokenValue',
      'https://user:pass@app111.mutant.ae/portal/profile?token=$tokenValue',
      'https://app111.mutant.ae/portal/profile?token=$tokenValue#fragment',
      'one11group://other?token=$tokenValue',
    ]) {
      expect(
        PinResetToken.fromLink(Uri.parse(input), base),
        isNull,
        reason: 'Invalid reset link must be rejected',
      );
    }
  });
}
