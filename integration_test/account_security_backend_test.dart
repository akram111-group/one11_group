import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/domain/entities/pin_reset_token.dart';
import 'package:one11_group/features/account/presentation/screens/account_security_screen.dart';
import 'package:one11_group/features/account/presentation/screens/safety_box_pin_screen.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_security_fixture.dart';
import 'fixtures/account_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'Account security native ${arabic ? 'Arabic dark' : 'English light'}',
      (tester) async {
        final session = await startFixtureApp();
        await session.signIn();
        final fixture = await AccountSecurityFixture.install();
        await AccountDesignFixture.install();
        final settings = getIt<SettingsBloc>();
        final oldLanguage = settings.language;
        final oldTheme = settings.themeMode;
        addTearDown(() async {
          settings.add(SettingsLanguageChanged(oldLanguage));
          await settings.stream.first;
          settings.add(SettingsThemeChanged(oldTheme));
          await settings.stream.first;
        });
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
        final suffix = arabic ? 'ar-dark' : 'en';
        final router = getIt<AppRouter>();
        Future<void> open(
          AccountSecurityAction action, {
          PinResetToken? token,
        }) async {
          unawaited(
            router.push(
              AccountSecurityRoute(action: action, initialToken: token),
            ),
          );
          await tester.pumpAndSettle();
        }

        Future<void> enter(String key, String text) async {
          final field = find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(EditableText),
          );
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          await tester.tap(field);
          await tester.pumpAndSettle();
          await tester.enterText(field, text);
          await tester.pumpAndSettle();
        }

        Future<void> submit() async {
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          final button = find.byKey(const ValueKey('security-submit'));
          if (button.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              button,
              200,
              scrollable: find.byType(Scrollable).last,
            );
          }
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          ScaffoldMessenger.of(tester.element(button)).hideCurrentSnackBar();
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pumpAndSettle();
        }

        await open(AccountSecurityAction.password);
        await binding.takeScreenshot('security-password-ios-$suffix');
        await enter('security-old-password', 'OldPass123');
        await enter('security-new-password', 'NewPass123');
        await enter('security-confirm-password', 'NewPass123');
        await submit();
        expect(fixture.passwordCalls, 1);
        await open(AccountSecurityAction.changePin);
        await binding.takeScreenshot('security-pin-ios-$suffix');
        await enter('old_pin', arabic ? '٠١٢٣' : '0123');
        await enter('new_pin', arabic ? '٠٠٤٢' : '0042');
        await enter('confirm_pin', '0042');
        await submit();
        expect(fixture.oldPin, '0123');
        expect(fixture.newPin, '0042');
        await open(
          AccountSecurityAction.confirmPinReset,
          token: PinResetToken(List.filled(60, 'A').join()),
        );
        expect(fixture.resetCalls, 0);
        await binding.takeScreenshot('security-reset-link-ios-$suffix');
        await submit();
        expect(fixture.resetCalls, 1);
        await binding.takeScreenshot('security-reset-complete-ios-$suffix');
        await submit();
        expect(find.byType(SafetyBoxPinScreen), findsOneWidget);
        await enter('pin-new', '0042');
        await enter('pin-confirm', '0042');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final save = find.byKey(const ValueKey('pin-save'));
        if (save.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            save,
            200,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('account-editor-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
        }
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
