import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/biometric_utils.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'package:one11_group/src/app.dart';
import 'fixtures/biometric_fixture.dart';
import 'fixtures/sign_in_fixture.dart';
import 'fixtures/verification_fixture.dart';
import 'fixtures/logout_http_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'new account login, OTP, restored secure session and backend logout',
    (tester) async {
      await application.main();
      await tester.pumpAndSettle();
      final settings = getIt<SettingsBloc>();
      final language = settings.language;
      final theme = settings.themeMode;
      final auth = getIt<AuthBloc>();
      final storage = getIt<TokenStorage>();
      final originalTokens = await storage.read();
      addTearDown(() async {
        final auth = getIt<AuthBloc>();
        final settings = getIt<SettingsBloc>();
        if (originalTokens == null) {
          await auth.signOut();
        } else {
          await auth.signIn(originalTokens);
        }
        settings.add(SettingsLanguageChanged(language));
        await settings.stream.first;
        settings.add(SettingsThemeChanged(theme));
        await settings.stream.first;
      });
      await auth.signOut();
      settings.add(SettingsLanguageChanged(LanguageEnum.english));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.light));
      await settings.stream.first;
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
      final restoredAuth = getIt<AuthBloc>();
      final restoredStorage = getIt<TokenStorage>();
      expect(restoredAuth.state, AuthStatus.unknown);
      expect((await restoredStorage.read())!.accessToken, 'verified-test-only');
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      expect(restoredAuth.state, AuthStatus.authenticated);
      final logoutHttp = LogoutHttpFixture();
      getIt<Dio>().httpClientAdapter = logoutHttp;
      unawaited(
        getIt<AppRouter>().replaceAll([
          const HomeRoute(children: [AccountRoute()]),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Native Client'), findsOneWidget);
      expect(find.text('native@example.com'), findsOneWidget);
      await binding.takeScreenshot('profile-backend-ios');
      await tap('account-row-community');
      await tap('community-nationality');
      await tap('community-choice-Canada');
      await enter('community-occupation', 'Designer');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await binding.takeScreenshot('community-backend-ios');
      await tap('community-join');
      expect(find.byKey(const ValueKey('community-sheet')), findsNothing);
      final joinRequest = logoutHttp.requests
          .where((request) => request.uri.path == '/api/user-community/join')
          .single;
      expect(joinRequest.method, 'POST');
      expect(joinRequest.headers['Authorization'], 'Bearer verified-test-only');
      final joinForm = joinRequest.data as FormData;
      expect(Map.fromEntries(joinForm.fields), {
        'nationality': 'Canada',
        'job_title': 'Designer',
      });
      expect(joinForm.files, isEmpty);

      unawaited(getIt<AppRouter>().push(VisaRoute()));
      await tester.pumpAndSettle();
      expect(find.text('India'), findsOneWidget);
      await tap('visa-passport');
      final country = find.byKey(const ValueKey('visa-choice-GB'));
      if (country.evaluate().isEmpty) {
        final search = find.byKey(const ValueKey('selection-search'));
        await tester.tap(search);
        await tester.pumpAndSettle();
        await tester.enterText(search, 'GB');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(country);
      await tester.tap(country);
      await tester.pumpAndSettle();
      expect(find.text('United Kingdom'), findsOneWidget);
      final nationalityRequest = logoutHttp.requests
          .where((request) => request.uri.path == '/api/profile/nationality')
          .single;
      expect(nationalityRequest.method, 'POST');
      expect(nationalityRequest.data, {'nationality': 'GB'});
      expect(
        nationalityRequest.headers['Authorization'],
        'Bearer verified-test-only',
      );
      await binding.takeScreenshot('visa-nationality-ios');
      await getIt<AppRouter>().maybePop();
      await tester.pumpAndSettle();
      final originalBiometrics = getIt<BiometricUtils>();
      final device = BiometricFixtureAuthenticator();
      await getIt.unregister<BiometricUtils>();
      getIt.registerSingleton<BiometricUtils>(BiometricUtils(device));
      addTearDown(() async {
        await getIt.unregister<BiometricUtils>();
        getIt.registerSingleton<BiometricUtils>(originalBiometrics);
      });
      unawaited(getIt<AppRouter>().push(const SaveBoxRoute()));
      await tester.pumpAndSettle();
      await enter('save-box-pin', '0000');
      await tap('save-box-open');
      expect(find.text('Invalid PIN'), findsOneWidget);
      expect(find.text('document.pdf'), findsNothing);
      await enter('save-box-pin', '0123');
      await tap('save-box-open');
      expect(find.text('document.pdf'), findsOneWidget);
      await binding.takeScreenshot('save-box-ios-unlocked');
      await tap('save-box-file-12');
      await tap('save-box-delete');
      await tester.pumpAndSettle();
      await tap('save-box-confirm-delete');
      expect(find.text('document.pdf'), findsNothing);
      await tap('save-box-lock');
      await tap('save-box-reset');
      expect(device.prompts, 1);
      expect(
        logoutHttp.requests.where((r) => r.uri.path == '/api/pin-reset'),
        hasLength(1),
      );
      expect(find.byKey(const ValueKey('save-box-pin')), findsOneWidget);
      expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
      final pinRequests = logoutHttp.requests
          .where((request) => request.uri.path == '/api/user-files')
          .toList();
      expect(pinRequests.length, 2);
      expect(
        pinRequests.last.headers['Authorization'],
        'Bearer verified-test-only',
      );
      await getIt<AppRouter>().maybePop();
      await tester.pumpAndSettle();
      await tap('account-row-signOut');
      await tap('account-confirm-sign-out');
      final profileRequest = logoutHttp.requests
          .where((request) => request.uri.path == '/api/profile')
          .first;
      expect(
        profileRequest.headers['Authorization'],
        'Bearer verified-test-only',
      );
      final logoutRequest = logoutHttp.requests
          .where((request) => request.uri.path == '/api/logout')
          .single;
      expect(
        logoutRequest.headers['Authorization'],
        'Bearer verified-test-only',
      );
      expect(logoutRequest.headers['Accept'], 'application/json');
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(await restoredStorage.read(), isNull);
      expect(restoredAuth.state, AuthStatus.unauthenticated);
      expect(getIt<SettingsBloc>().language, LanguageEnum.english);
      expect(getIt<SettingsBloc>().themeMode, ThemeMode.light);
      await restoredAuth.restore();
      expect(restoredAuth.state, AuthStatus.unauthenticated);
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('logout-ios-sign-in');
    },
  );
}
