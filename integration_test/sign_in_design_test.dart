import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/routes/navigation_service.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'fixtures/sign_in_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native sign-in layout, keyboard and Arabic fallback', (
    tester,
  ) async {
    await application.main();
    await tester.pumpAndSettle();
    await SignInFixture.install();
    final settings = getIt<SettingsBloc>();
    final originalLanguage = settings.language;
    final originalTheme = settings.themeMode;
    addTearDown(() async {
      settings.add(SettingsLanguageChanged(originalLanguage));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(originalTheme));
      await settings.stream.first;
    });
    settings.add(SettingsLanguageChanged(LanguageEnum.english));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.light));
    await settings.stream.first;
    unawaited(getIt<AppRouter>().push(SignInRoute()));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('sign-in-ios-en');

    final phone = find.descendant(
      of: find.byKey(const ValueKey('sign-in-phone')),
      matching: find.byType(EditableText),
    );
    final password = find.descendant(
      of: find.byKey(const ValueKey('sign-in-password')),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(phone);
    await tester.pumpAndSettle();
    await tester.tap(phone);
    await tester.enterText(phone, '501234567');
    await tester.ensureVisible(password);
    await tester.pumpAndSettle();
    await tester.tap(password);
    await tester.enterText(password, 'test-only-password');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final submit = find.byKey(const ValueKey('sign-in-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This service is currently unavailable. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Recreate the route so the screenshot contains no typed test credentials.
    getIt<NavigationService>().messengerKey.currentState?.clearSnackBars();
    await tester.pumpAndSettle();
    await getIt<AppRouter>().maybePop();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    unawaited(getIt<AppRouter>().push(SignInRoute()));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الدخول'), findsNWidgets(2));
    expect(
      Directionality.of(tester.element(find.byType(SignInScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('sign-in-ios-ar-dark');
  });
}
