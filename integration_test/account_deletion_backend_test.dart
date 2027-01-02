import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';
import 'fixtures/account_deletion_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'own account deletion native ${arabic ? 'Arabic dark' : 'English light'} (fixture only)',
      (tester) async {
        final session = await startFixtureApp();
        await session.signIn();
        await AccountDesignFixture.install();
        final fixture = await AccountDeletionFixture.install();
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
        await tester.pumpAndSettle();
        unawaited(
          getIt<AppRouter>().replaceAll([
            const HomeRoute(children: [AccountRoute()]),
          ]),
        );
        await tester.pumpAndSettle();
        Future<void> tap(String key) async {
          final finder = find.byKey(ValueKey(key));
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tap('account-delete');
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const ValueKey('account-confirm-delete')),
              )
              .onPressed,
          isNull,
        );
        await tap('account-delete-cancel');
        expect(fixture.calls, 0);
        await tap('account-delete');
        await tap('account-delete-consent');
        await binding.takeScreenshot(
          'delete-account-${arabic ? 'ar-dark' : 'en'}',
        );
        await tap('account-confirm-delete');
        expect(fixture.calls, 1);
        expect(getIt<AuthBloc>().state, AuthStatus.unauthenticated);
        expect(getIt<AppRouter>().stack.map((r) => r.name), [SignInRoute.name]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
