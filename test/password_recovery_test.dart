import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/features/auth/presentation/blocs/password_recovery/password_recovery_bloc.dart';
import 'package:one11_group/features/auth/data/repositories/password_recovery_repository_impl.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/core/domain/entities/failures.dart';

class Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  bool cookie = true;
  Object? responseBody;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    requests.add(o);
    return ResponseBody.fromString(
      jsonEncode(
        responseBody ??
            {
              'message': status == 200 ? 'Success' : 'User not found.',
              'data': o.path == 'verify-otp'
                  ? {'token': 'temporary-reset-token'}
                  : null,
            },
      ),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        if (cookie && o.path == 'verify-otp')
          'set-cookie': [
            'laravel_session=test-session; Path=/; Secure; HttpOnly',
          ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Adapter adapter;
  late PasswordRecoveryRepositoryImpl repository;
  setUp(() {
    adapter = Adapter();
    repository = PasswordRecoveryRepositoryImpl(
      Dio(BaseOptions(baseUrl: 'https://api.test/api/'))
        ..httpClientAdapter = adapter,
    );
  });
  tearDown(() => repository.dispose());
  test(
    'recovery Bloc rejects out-of-order and duplicate submissions and permits OTP retry',
    () async {
      final bloc = PasswordRecoveryBloc(passwordRecoveryRepository: repository);
      addTearDown(bloc.close);
      const start = PasswordRecoveryCodeRequested(
        destination: SignInVerificationRequired(username: 'user@example.com'),
      );
      const verify = PasswordRecoveryVerificationRequested(code: '012345');
      const reset = PasswordRecoveryChangeRequested(
        password: 'Password123',
        confirmation: 'Password123',
      );
      final sent = bloc.stream.firstWhere((s) => s is PasswordRecoveryCodeSent);
      bloc
        ..add(reset)
        ..add(verify)
        ..add(start)
        ..add(start);
      expect((await sent).step, PasswordRecoveryStep.verification);
      expect(adapter.requests.map((r) => r.path), ['forgot-password']);
      adapter.status = 422;
      final failure = bloc.stream.firstWhere(
        (s) => s is PasswordRecoveryFailure,
      );
      bloc.add(verify);
      final failed = await failure;
      expect(failed.step, PasswordRecoveryStep.verification);
      expect(failed.destination, same(start.destination));
      adapter.status = 200;
      final verified = bloc.stream.firstWhere(
        (s) => s is PasswordRecoveryVerified,
      );
      bloc.add(verify);
      await verified;
      final completed = bloc.stream.firstWhere(
        (s) => s is PasswordRecoverySuccessful,
      );
      bloc
        ..add(reset)
        ..add(reset);
      await completed;
      expect(adapter.requests.map((r) => r.path), [
        'forgot-password',
        'verify-otp',
        'verify-otp',
        'reset-password',
      ]);
    },
  );
  for (final destination in [
    const SignInVerificationRequired(username: 'user@example.com'),
    const SignInVerificationRequired(username: '0501234567', areaCode: '971'),
  ]) {
    test(
      'recovery ${destination.isEmail} verifies before public reset request',
      () async {
        expect((await repository.requestCode(destination)).isRight(), isTrue);
        expect((await repository.resend()).isRight(), isTrue);
        expect((await repository.verify('012345')).isRight(), isTrue);
        expect(
          (await repository.changePassword(
            'Password123',
            'Password123',
          )).isRight(),
          isTrue,
        );
        expect(adapter.requests.map((o) => o.path), [
          'forgot-password',
          'resend-otp',
          'verify-otp',
          'reset-password',
        ]);
        final verify = adapter.requests[2];
        expect(verify.data, {
          'username': destination.username,
          if (destination.areaCode != null) 'areaCode': destination.areaCode,
          'otp': '012345',
          'type': 'resetPassword',
        });
        expect(verify.headers.containsKey('Authorization'), isFalse);
        final change = adapter.requests.last;
        expect(change.headers.containsKey('Authorization'), isFalse);
        expect(change.headers.containsKey('Cookie'), isFalse);
        expect(change.headers['Accept'], 'application/json');
        expect(change.method, 'PUT');
        expect(change.data, {
          'username': destination.username,
          if (destination.areaCode != null) 'areaCode': destination.areaCode,
          'password': 'Password123',
          'password_confirmation': 'Password123',
        });
        expect(
          (await repository.changePassword(
            'Password123',
            'Password123',
          )).isLeft(),
          isTrue,
        );
        expect(adapter.requests.length, 4);
      },
    );
  }
  test(
    'cannot reset before OTP; verified recovery works without cookies',
    () async {
      expect(
        (await repository.changePassword(
          'Password123',
          'Password123',
        )).isLeft(),
        isTrue,
      );
      expect(adapter.requests, isEmpty);
      await repository.requestCode(
        const SignInVerificationRequired(username: 'user@example.com'),
      );
      adapter.cookie = false;
      expect((await repository.verify('012345')).isRight(), isTrue);
      expect(
        (await repository.changePassword(
          'Password123',
          'Password123',
        )).isRight(),
        isTrue,
      );
      expect(adapter.requests.length, 3);
    },
  );
  test(
    'invalid identifier/code and missing mobile prefix make no request',
    () async {
      expect(
        (await repository.requestCode(
          const SignInVerificationRequired(username: '12345'),
        )).isLeft(),
        isTrue,
      );
      expect((await repository.verify('123')).isLeft(), isTrue);
      expect((await repository.resend()).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    },
  );
  test('failed OTP cannot unlock reset, and retry can succeed', () async {
    await repository.requestCode(
      const SignInVerificationRequired(username: 'user@example.com'),
    );
    adapter.status = 400;
    expect((await repository.verify('012345')).isLeft(), isTrue);
    expect(
      (await repository.changePassword('Password123', 'Password123')).isLeft(),
      isTrue,
    );
    adapter.status = 200;
    expect((await repository.verify('012345')).isRight(), isTrue);
    expect(
      (await repository.changePassword('Password123', 'Password123')).isRight(),
      isTrue,
    );
  });
  test('404 request failure has no pending recovery challenge', () async {
    adapter.status = 404;
    expect(
      (await repository.requestCode(
        const SignInVerificationRequired(username: 'user@example.com'),
      )).isLeft(),
      isTrue,
    );
    expect((await repository.resend()).isLeft(), isTrue);
    expect(adapter.requests.length, 1);
  });

  for (final status in [404, 422, 429, 500]) {
    test(
      'reset $status stays retryable without clearing verification',
      () async {
        await repository.requestCode(
          const SignInVerificationRequired(username: 'user@example.com'),
        );
        await repository.verify('012345');
        adapter.status = status;
        adapter.responseBody = {
          'message': 'Reset failed',
          if (status == 422)
            'errors': {
              'password': ['Check password'],
            },
        };
        final result = await repository.changePassword(
          'Password123',
          'Password123',
        );
        final failure =
            result.fold((failure) => failure, (_) => fail('Expected failure'))
                as ServerFailure;
        expect(failure.statusCode, status);
        if (status == 422) {
          expect(failure.fieldErrors['password'], ['Check password']);
        }
        adapter.status = 200;
        adapter.responseBody = null;
        expect(
          (await repository.changePassword(
            'Password123',
            'Password123',
          )).isRight(),
          isTrue,
        );
      },
    );
  }

  test(
    'weak, long and mismatched passwords never reach reset endpoint',
    () async {
      await repository.requestCode(
        const SignInVerificationRequired(username: 'user@example.com'),
      );
      await repository.verify('012345');
      for (final (password, confirmation) in [
        ('short', 'short'),
        ('password123', 'password123'),
        ('PASSWORD123', 'PASSWORD123'),
        ('PasswordOnly', 'PasswordOnly'),
        ('Password123', 'Different123'),
        ('A1${'a' * 99}', 'A1${'a' * 99}'),
      ]) {
        expect(
          (await repository.changePassword(password, confirmation)).isLeft(),
          isTrue,
        );
      }
      expect(adapter.requests.length, 2);
    },
  );
}
