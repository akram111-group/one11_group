import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/features/auth/domain/repositories/verification_repository.dart';
import 'package:one11_group/features/auth/presentation/blocs/verification/verification_bloc.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/sign_in_fixture.dart';
import '../integration_test/fixtures/verification_fixture.dart';
import 'helpers/auth_harness.dart';

class _PendingVerification implements VerificationRepository {
  final response = Completer<Either<Failure, SessionTokens>>();
  int verifies = 0, resends = 0;
  Future<Either<Failure, Unit>>? pendingResend;
  @override
  Future<Either<Failure, SessionTokens>> verify(
    SignInVerificationRequired challenge,
    String code,
  ) {
    ++verifies;
    return response.future;
  }

  @override
  Future<Either<Failure, Unit>> resend(
    SignInVerificationRequired challenge,
  ) async {
    ++resends;
    return pendingResend ?? const Right(unit);
  }
}

class _DelayedSaveStorage extends TokenStorage {
  _DelayedSaveStorage() : super(const FlutterSecureStorage());
  final saved = Completer<void>();
  final release = Completer<void>();
  @override
  Future<void> save(SessionTokens tokens) async {
    await super.save(tokens);
    saved.complete();
    await release.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  const emailChallenge = SignInVerificationRequired(
    username: 'user@example.com',
  );

  Finder editable(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(EditableText),
  );
  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'new account login opens verification, resend clears code, OTP signs in',
    (tester) async {
      late SignInFixture login;
      late VerificationFixture verification;
      await pumpAuthApp(
        tester,
        route: SignInRoute(),
        afterInjection: () async {
          login = await SignInFixture.install();
          login.outcome = emailChallenge;
          verification = await VerificationFixture.install();
        },
      );
      await tap(tester, 'sign-in-toggle-mode');
      await tester.enterText(editable('sign-in-email'), 'user@example.com');
      await tester.enterText(editable('sign-in-password'), 'Password123');
      await tap(tester, 'sign-in-submit');
      expect(getIt<AppRouter>().current.name, VerificationRoute.name);
      expect(find.textContaining('user@example.com'), findsOneWidget);
      expect(login.calls, 1);
      expect(verification.resends, 0);
      expect(await getIt<TokenStorage>().read(), isNull);

      final verify = find.descendant(
        of: find.byKey(const ValueKey('otp-verify')),
        matching: find.byType(ElevatedButton),
      );
      expect(tester.widget<ElevatedButton>(verify).onPressed, isNull);
      await tester.enterText(editable('otp-code'), '123');
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(verify).onPressed, isNull);
      await tester.enterText(editable('otp-code'), '654321');
      await tap(tester, 'otp-verify');
      expect(find.text('OTP does not match!'), findsOneWidget);
      expect(await getIt<TokenStorage>().read(), isNull);
      await tap(tester, 'otp-resend');
      expect(verification.resends, 1);
      expect(
        tester.widget<EditableText>(editable('otp-code')).controller.text,
        '',
      );
      expect(tester.widget<ElevatedButton>(verify).onPressed, isNull);
      await tester.enterText(editable('otp-code'), '٠١٢٣٤٥');
      await tap(tester, 'otp-verify');
      expect(verification.lastCode, '012345');
      expect(getIt<AuthBloc>().state, AuthStatus.authenticated);
      expect(
        (await getIt<TokenStorage>().read())!.accessToken,
        'verified-test-only',
      );
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
      expect(
        getIt<AppRouter>().stack.where(
          (entry) =>
              [SignInRoute.name, VerificationRoute.name].contains(entry.name),
        ),
        isEmpty,
      );
    },
  );

  testWidgets('verified account signs in directly without an OTP request', (
    tester,
  ) async {
    late VerificationFixture verification;
    await pumpAuthApp(
      tester,
      route: SignInRoute(),
      afterInjection: () async {
        final fixture = await SignInFixture.install();
        fixture.outcome = const SignInAuthenticated(
          SessionTokens(accessToken: 'direct-test-token'),
        );
        verification = await VerificationFixture.install();
      },
    );
    await tester.enterText(editable('sign-in-phone'), '501234567');
    await tester.enterText(editable('sign-in-password'), 'p');
    await tap(tester, 'sign-in-submit');
    expect(verification.verifies, 0);
    expect(verification.resends, 0);
    expect(
      (await getIt<TokenStorage>().read())!.accessToken,
      'direct-test-token',
    );
    expect(getIt<AppRouter>().current.name, HomeRoute.name);
  });

  testWidgets(
    'failed resend retains code, then retry clears it without signing in',
    (tester) async {
      late VerificationFixture fixture;
      await pumpAuthApp(
        tester,
        route: VerificationRoute(challenge: emailChallenge),
        afterInjection: () async {
          fixture = await VerificationFixture.install();
        },
      );
      await tester.enterText(editable('otp-code'), '012345');
      fixture.failure = const ServerFailure(
        errorCode: ServerErrorCode.invalidData,
        statusCode: 400,
        message: 'User not found.',
      );
      await tap(tester, 'otp-resend');
      expect(find.text('User not found.'), findsOneWidget);
      expect(
        tester.widget<EditableText>(editable('otp-code')).controller.text,
        '012345',
      );
      expect(getIt<AppRouter>().current.name, VerificationRoute.name);
      expect(await getIt<TokenStorage>().read(), isNull);
      fixture.failure = null;
      await tap(tester, 'otp-resend');
      expect(
        tester.widget<EditableText>(editable('otp-code')).controller.text,
        '',
      );
      expect(fixture.resends, 2);
      expect(getIt<AppRouter>().current.name, VerificationRoute.name);
      expect(await getIt<TokenStorage>().read(), isNull);
    },
  );

  testWidgets(
    'login field errors map to active username and password controls',
    (tester) async {
      await pumpAuthApp(
        tester,
        route: SignInRoute(),
        afterInjection: () async {
          final fixture = await SignInFixture.install();
          fixture.failure = const ServerFailure(
            errorCode: ServerErrorCode.wrongInput,
            statusCode: 422,
            fieldErrors: {
              'username': ['Check mobile number.'],
              'password': ['Check password.'],
            },
          );
        },
      );
      await tester.enterText(editable('sign-in-phone'), '501234567');
      await tester.enterText(editable('sign-in-password'), 'p');
      await tap(tester, 'sign-in-submit');
      expect(find.text('Check mobile number.'), findsWidgets);
      expect(find.text('Check password.'), findsWidgets);
      final button = find.descendant(
        of: find.byKey(const ValueKey('sign-in-submit')),
        matching: find.byType(ElevatedButton),
      );
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    },
  );

  for (final size in [
    const Size(280, 653),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets('verification fits $size $language $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await pumpAuthApp(
              tester,
              route: VerificationRoute(
                challenge: const SignInVerificationRequired(
                  username: '0501234567',
                  areaCode: '971',
                ),
              ),
              language: language,
              theme: theme,
              afterInjection: () async {
                await VerificationFixture.install();
              },
            );
            await tester.ensureVisible(
              find.byKey(const ValueKey('otp-resend')),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              tester.widget<EditableText>(editable('otp-code')).textDirection,
              TextDirection.ltr,
            );
          });
        }
      }
    }
  }

  test('late verification cannot authenticate a disposed screen', () async {
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final repository = _PendingVerification();
    final bloc = VerificationBloc(
      verificationRepository: repository,
      session: auth,
      challenge: emailChallenge,
    );
    addTearDown(auth.close);
    bloc.add(VerificationSubmitted('012345'));
    await bloc.close();
    repository.response.complete(
      const Right(SessionTokens(accessToken: 'stale-test-token')),
    );
    await pumpEventQueue();
    expect(await storage.read(), isNull);
  });

  test(
    'verification and resend cannot overlap; retry works after failure',
    () async {
      final auth = AuthBloc(
        storage: TokenStorage(const FlutterSecureStorage()),
      );
      final repository = _PendingVerification();
      final bloc = VerificationBloc(
        verificationRepository: repository,
        session: auth,
        challenge: emailChallenge,
      );
      addTearDown(auth.close);
      addTearDown(bloc.close);
      bloc.add(VerificationSubmitted('012345'));
      bloc.add(VerificationSubmitted('012345'));
      await pumpEventQueue();
      bloc.add(VerificationResendRequested());
      await pumpEventQueue();
      expect(repository.verifies, 1);
      expect(repository.resends, 0);
      repository.response.complete(
        const Left(ServerFailure(errorCode: ServerErrorCode.invalidData)),
      );
      await pumpEventQueue();
      final resendResponse = Completer<Either<Failure, Unit>>();
      repository.pendingResend = resendResponse.future;
      bloc.add(VerificationResendRequested());
      bloc.add(VerificationSubmitted('012345'));
      await pumpEventQueue();
      bloc.add(VerificationResendRequested());
      await pumpEventQueue();
      expect(repository.verifies, 1);
      expect(repository.resends, 1);
      resendResponse.complete(const Right(unit));
      await pumpEventQueue();
      expect(bloc.state, isA<VerificationSuccessful>());
      expect(bloc.state.data, same(emailChallenge));
      expect(auth.state, isNot(AuthStatus.authenticated));
    },
  );

  test('older verification cannot replace a newer session', () async {
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final repository = _PendingVerification();
    final bloc = VerificationBloc(
      verificationRepository: repository,
      session: auth,
      challenge: emailChallenge,
    );
    addTearDown(auth.close);
    addTearDown(bloc.close);
    bloc.add(VerificationSubmitted('012345'));
    await auth.signIn(const SessionTokens(accessToken: 'new-test-session'));
    repository.response.complete(
      const Right(SessionTokens(accessToken: 'old-test-session')),
    );
    await pumpEventQueue();
    expect((await storage.read())!.accessToken, 'new-test-session');
    expect(bloc.state, isA<VerificationFailure>());
  });

  test(
    'sign-out during token persistence cancels verification success',
    () async {
      final storage = _DelayedSaveStorage();
      final auth = AuthBloc(storage: storage);
      final repository = _PendingVerification();
      final bloc = VerificationBloc(
        verificationRepository: repository,
        session: auth,
        challenge: emailChallenge,
      );
      addTearDown(auth.close);
      addTearDown(bloc.close);
      bloc.add(VerificationSubmitted('012345'));
      repository.response.complete(
        const Right(SessionTokens(accessToken: 'cancelled-test-session')),
      );
      await storage.saved.future;
      await auth.signOut();
      storage.release.complete();
      await pumpEventQueue();
      expect(await storage.read(), isNull);
      expect(auth.state, AuthStatus.unauthenticated);
      expect(bloc.state, isA<VerificationFailure>());
    },
  );
}
