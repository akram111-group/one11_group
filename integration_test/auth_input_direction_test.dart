import 'dart:async';
import 'dart:io';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'app_design_audit_test.dart' show AppDesignAuditBinding;
import 'fixtures/fixture_app.dart';

void main() {
  final binding = AppDesignAuditBinding();
  final platform = Platform.isAndroid ? 'android' : 'ios';
  testWidgets('Credential direction and phone digits in both app languages', (
    tester,
  ) async {
    await startFixtureApp();
    await tester.pumpAndSettle();
    final settings = getIt<SettingsBloc>();
    final oldLanguage = settings.language, oldTheme = settings.themeMode;
    addTearDown(() async {
      settings.add(SettingsLanguageChanged(oldLanguage));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(oldTheme));
      await settings.stream.first;
    });
    for (final language in LanguageEnum.values) {
      settings.add(SettingsLanguageChanged(language));
      await settings.stream.first;
      settings.add(
        SettingsThemeChanged(
          language == LanguageEnum.arabic ? ThemeMode.dark : ThemeMode.light,
        ),
      );
      await settings.stream.first;
      for (final screen in <({PageRouteInfo route, String prefix})>[
        (route: SignInRoute(), prefix: 'sign-in'),
        (route: CreateAccountRoute(), prefix: 'create-account'),
        (route: UaePassSignUpRoute(), prefix: 'uae-pass'),
      ]) {
        unawaited(getIt<AppRouter>().replaceAll([screen.route]));
        await tester.pumpAndSettle();
        Finder field(String suffix) => find.descendant(
          of: find.byKey(ValueKey('${screen.prefix}-$suffix')),
          matching: find.byType(EditableText),
        );
        void check(Finder finder) {
          final input = tester.widget<EditableText>(finder);
          expect(input.textDirection, TextDirection.ltr);
          expect(input.textAlign, TextAlign.left);
          expect(Directionality.of(tester.element(finder)), TextDirection.ltr);
        }

        final phone = field('phone');
        await tester.ensureVisible(phone);
        await tester.enterText(phone, '٥٠١۲۳٤٥٦٧');
        check(phone);
        expect(tester.widget<EditableText>(phone).controller.text, '501234567');
        final password = field('password');
        await tester.ensureVisible(password);
        await tester.enterText(password, 'Sample12!');
        final reveal = find.descendant(
          of: find.byKey(ValueKey('${screen.prefix}-password')),
          matching: find.byType(IconButton),
        );
        await tester.ensureVisible(reveal);
        await tester.tap(reveal);
        await tester.pumpAndSettle();
        check(password);
        expect(tester.widget<EditableText>(password).obscureText, isFalse);
        if (screen.prefix == 'sign-in') {
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          final toggle = find.byKey(const ValueKey('sign-in-toggle-mode'));
          await tester.ensureVisible(toggle);
          await tester.tap(toggle);
          await tester.pumpAndSettle();
        }
        final email = field('email');
        await tester.ensureVisible(email);
        await tester.enterText(email, 'name+tag@example.com');
        check(email);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(email);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await binding.takeScreenshot(
          'auth-direction-${screen.prefix}-$platform-${language.code}',
        );
      }
    }
  });
}
