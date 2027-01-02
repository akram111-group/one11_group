import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/font_licenses.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/biometric_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'biometric opt-in, locked session, cancellation and unlock ${arabic ? 'Arabic dark' : 'English light'}',
      (tester) async {
        registerFontLicenses();
        await configureInjection('dev');
        final fixture = await BiometricFixtureSession.install();
        final settings = getIt<SettingsBloc>();
        settings.add(
          SettingsLanguageChanged(
            arabic ? LanguageEnum.arabic : LanguageEnum.english,
          ),
        );
        await settings.stream.first;
        settings.add(
          SettingsThemeChanged(arabic ? ThemeMode.dark : ThemeMode.light),
        );
        await settings.stream.first;
        runApp(const App());
        await tester.pumpAndSettle();
        await getIt<AppRouter>().replaceAll([
          const HomeRoute(children: [AccountRoute()]),
        ]);
        await tester.pumpAndSettle();
        Future<void> tap(String key) async {
          final finder = find.byKey(ValueKey(key));
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tap('account-row-biometric');
        expect(await fixture.service.isEnabled(), isTrue);
        expect(fixture.device.biometricOnlyRequested, isTrue);
        await binding.takeScreenshot(
          'biometric-enabled-${arabic ? 'ar-dark' : 'en'}',
        );
        await fixture.auth.lockSavedSession();
        await tester.pumpAndSettle();
        await getIt<AppRouter>().replaceAll([
          const HomeRoute(),
        ], updateExistingRoutes: false);
        await tester.pumpAndSettle();
        expect(fixture.auth.state, AuthStatus.unauthenticated);
        expect(await fixture.storage.read(), isNull);
        await tap('home-sign-in');
        expect(find.byKey(const ValueKey('sign-in-biometric')), findsOneWidget);
        await binding.takeScreenshot(
          'biometric-sign-in-${arabic ? 'ar-dark' : 'en'}',
        );
        fixture.device.result = false;
        final before = fixture.account.loads;
        await tap('sign-in-biometric');
        expect(fixture.account.loads, before);
        expect(fixture.auth.state, AuthStatus.unauthenticated);
        fixture.device.result = true;
        await tap('sign-in-biometric');
        expect(fixture.auth.state, AuthStatus.authenticated);
        expect(getIt<AppRouter>().current.name, HomeRoute.name);
        await getIt<AppRouter>().replaceAll([
          const HomeRoute(children: [AccountRoute()]),
        ], updateExistingRoutes: false);
        await tester.pumpAndSettle();
        await tap('account-row-biometric');
        expect(await fixture.service.isEnabled(), isFalse);
        expect(fixture.auth.state, AuthStatus.authenticated);
        await fixture.auth.signOut();
        expect(await fixture.service.canLogin(), isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
