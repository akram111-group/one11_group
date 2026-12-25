import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/account/presentation/widgets/account_settings_row.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/biometric_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<BiometricFixtureSession> open(
    WidgetTester tester, {
    bool locked = true,
    bool account = false,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    VoidCallback? onAuthenticated,
    List<BiometricType>? types,
  }) async {
    late BiometricFixtureSession fixture;
    await pumpAuthApp(
      tester,
      route: account
          ? const HomeRoute(children: [AccountRoute()])
          : SignInRoute(onAuthenticated: onAuthenticated),
      language: language,
      theme: theme,
      afterInjection: () async {
        fixture = await BiometricFixtureSession.install(locked: locked);
        if (types != null) fixture.device.types = types;
      },
    );
    return fixture;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Account opt-in uses native biometrics and never a preference API',
    (tester) async {
      final fixture = await open(tester, account: true, locked: false);
      final row = find.byKey(const ValueKey('account-row-biometric'));
      AccountToggle toggle() => tester.widget<AccountToggle>(
        find.descendant(of: row, matching: find.byType(AccountToggle)),
      );
      expect(toggle().value, isFalse);
      await tap(tester, 'account-row-biometric');
      expect(toggle().value, isTrue);
      expect(fixture.device.prompts, 1);
      expect(fixture.account.saves, 0);
      await tap(tester, 'account-row-biometric');
      expect(toggle().value, isFalse);
      expect(fixture.device.prompts, 1);
      expect(fixture.auth.state, AuthStatus.authenticated);
    },
  );
  testWidgets(
    'Face ID signs in without blank password submission and opens Home',
    (tester) async {
      final fixture = await open(tester);
      expect(find.text('Sign in with Face ID'), findsOneWidget);
      expect(
        tester
            .widget<BaseElevatedButton>(
              find.byKey(const ValueKey('sign-in-submit')),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, 'sign-in-biometric');
      expect(fixture.auth.state, AuthStatus.authenticated);
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
    },
  );
  testWidgets('biometric success preserves a private-action continuation', (
    tester,
  ) async {
    var completed = false;
    final fixture = await open(tester, onAuthenticated: () => completed = true);
    await tap(tester, 'sign-in-biometric');
    expect(completed, isTrue);
    expect(fixture.auth.state, AuthStatus.authenticated);
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
  });
  testWidgets(
    'cancel keeps password fallback, remains locked and does not fetch profile',
    (tester) async {
      final fixture = await open(tester);
      fixture.device.result = false;
      final before = fixture.account.loads;
      await tap(tester, 'sign-in-biometric');
      expect(fixture.account.loads, before);
      expect(fixture.auth.state, AuthStatus.unauthenticated);
      expect(await fixture.storage.read(), isNull);
      expect(find.byKey(const ValueKey('sign-in-password')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
  testWidgets('no opt-in hides biometric login', (tester) async {
    await open(tester, locked: false);
    expect(find.byKey(const ValueKey('sign-in-biometric')), findsNothing);
  });
  testWidgets('no available sensor hides biometric login', (tester) async {
    await open(tester, types: []);
    expect(find.byKey(const ValueKey('sign-in-biometric')), findsNothing);
  });
  testWidgets('generic Android strength reports use a biometric label', (
    tester,
  ) async {
    await open(tester, types: [BiometricType.strong]);
    expect(find.text('Sign in with biometrics'), findsOneWidget);
  });
  testWidgets('fingerprint devices show their supported method', (
    tester,
  ) async {
    await open(tester, types: [BiometricType.fingerprint]);
    expect(find.text('Sign in with fingerprint'), findsOneWidget);
  });
  for (final size in [const Size(280, 653), const Size(568, 320)]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'biometric sign in fits $size $language $theme at large text',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.platformDispatcher.textScaleFactorTestValue = 3;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetViewPadding();
              tester.view.resetPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            await tester.ensureVisible(
              find.byKey(const ValueKey('sign-in-biometric')),
            );
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('sign-in-biometric')).hitTestable(),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
