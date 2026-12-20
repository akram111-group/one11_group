import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'package:one11_group/src/app.dart';
import 'fixtures/sign_in_fixture.dart';
import 'fixtures/verification_fixture.dart';
import 'fixtures/account_fixture.dart';
import 'fixtures/logout_http_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'new account login, OTP, restored secure session and backend logout',
    (tester) async {
      await application.main();
      await tester.pumpAndSettle();
      final settings = getIt<AppSettings>();
      final language = settings.language;
      final theme = settings.themeMode;
      final auth = getIt<AuthCubit>();
      final storage = getIt<TokenStorage>();
      final originalTokens = await storage.read();
      addTearDown(() async {
        final auth = getIt<AuthCubit>();
        final settings = getIt<AppSettings>();
        if (originalTokens == null) {
          await auth.signOut();
        } else {
          await auth.signIn(originalTokens);
        }
        await settings.setLanguage(language);
        await settings.setThemeMode(theme);
      });
      await auth.signOut();
      await settings.setLanguage(LanguageEnum.english);
      await settings.setThemeMode(ThemeMode.light);
      final login = await SignInFixture.install();
      login.outcome = const SignInVerificationRequired(
        username: 'new-client@example.com',
      );
      final verification = await VerificationFixture.install();
      unawaited(getIt<AppRouter>().replaceAll([SignInRoute()]));
      await tester.pumpAndSettle();
      Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(EditableText),
      );
      Future<void> tap(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> enter(String key, String value) async {
        final input = field(key);
        await tester.ensureVisible(input);
        await tester.pumpAndSettle();
        await tester.tap(input);
        await tester.pumpAndSettle();
        await tester.enterText(input, value);
        await tester.pumpAndSettle();
      }

      await tap('sign-in-toggle-mode');
      await enter('sign-in-email', 'new-client@example.com');
      await enter('sign-in-password', 'Password123');
      await tap('sign-in-submit');
      expect(getIt<AppRouter>().current.name, VerificationRoute.name);
      expect(await storage.read(), isNull);
      await binding.takeScreenshot('login-verification-ios-en');
      await enter('otp-code', '654321');
      await tap('otp-verify');
      expect(find.text('OTP does not match!'), findsOneWidget);
      expect(await storage.read(), isNull);
      await tap('otp-resend');
      expect(verification.resends, 1);
      expect(
        tester.widget<EditableText>(field('otp-code')).controller.text,
        '',
      );
      await enter('otp-code', '٠١٢٣٤٥');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(field('otp-code')).controller.text,
        '012345',
      );
      final form = tester
          .widget<ReactiveForm>(find.byType(ReactiveForm).first)
          .formGroup;
      expect(
        form.valid,
        isTrue,
        reason: form.controls
            .map((key, value) => MapEntry(key, value.errors))
            .toString(),
      );
      await tap('otp-verify');
      expect(verification.lastCode, '012345');
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
      expect((await storage.read())!.accessToken, 'verified-test-only');
      expect(auth.state, AuthStatus.authenticated);
      expect(tester.takeException(), isNull);

      // Recreate the dependency graph and root widget while retaining the real
      // simulator Keychain, so no in-memory token can satisfy this assertion.
      await tester.pumpWidget(const SizedBox.shrink());
      await resetInjection();
      await configureInjection('dev');
      final restoredAuth = getIt<AuthCubit>();
      final restoredStorage = getIt<TokenStorage>();
      expect(restoredAuth.state, AuthStatus.unknown);
      expect((await restoredStorage.read())!.accessToken, 'verified-test-only');
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      expect(restoredAuth.state, AuthStatus.authenticated);
      final logoutHttp = LogoutHttpFixture();
      getIt<Dio>().httpClientAdapter = logoutHttp;
      await AccountDesignFixture.install();
      unawaited(
        getIt<AppRouter>().replaceAll([
          const HomeRoute(children: [AccountRoute()]),
        ]),
      );
      await tester.pumpAndSettle();
      await tap('account-row-signOut');
      await tap('account-confirm-sign-out');
      expect(logoutHttp.requests.length, 1);
      expect(
        logoutHttp.requests.single.headers['Authorization'],
        'Bearer verified-test-only',
      );
      expect(logoutHttp.requests.single.headers['Accept'], 'application/json');
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(await restoredStorage.read(), isNull);
      expect(restoredAuth.state, AuthStatus.unauthenticated);
      expect(getIt<AppSettings>().language, LanguageEnum.english);
      expect(getIt<AppSettings>().themeMode, ThemeMode.light);
      await restoredAuth.restore();
      expect(restoredAuth.state, AuthStatus.unauthenticated);
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('logout-ios-sign-in');
    },
  );
}
