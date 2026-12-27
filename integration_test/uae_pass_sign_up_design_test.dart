import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/routes/navigation_service.dart';
import 'package:one11_group/features/auth/presentation/screens/uae_pass_sign_up_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'package:reactive_forms/reactive_forms.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native UAE PASS signup navigation, date, keyboard and Arabic', (
    tester,
  ) async {
    await application.main();
    await tester.pumpAndSettle();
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
    unawaited(getIt<AppRouter>().push(CreateAccountRoute()));
    await tester.pumpAndSettle();
    final provider = find.byKey(const ValueKey('create-account-uae-pass'));
    await tester.ensureVisible(provider);
    await tester.pumpAndSettle();
    await tester.tap(provider);
    await tester.pumpAndSettle();
    expect(find.byType(UaePassSignUpScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('uae-pass-sign-up-ios-en');

    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('uae-pass-sign-up-ios-en-bottom');

    for (final entry in {
      'first-name': 'Alex',
      'last-name': 'Demo',
      'email': 'demo@example.com',
      'phone': '501234567',
      'password': 'test-only-password',
      'confirm-password': 'different-password',
    }.entries) {
      final input = find.descendant(
        of: find.byKey(ValueKey('uae-pass-${entry.key}')),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(input);
      await tester.pumpAndSettle();
      await tester.tap(input);
      await tester.enterText(input, entry.value);
      await tester.pumpAndSettle();
    }
    final dob = find.byKey(const ValueKey('uae-pass-birth-date'));
    await tester.ensureVisible(dob);
    await tester.pumpAndSettle();
    await tester.tap(dob);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(find.byType(YearPicker), findsOneWidget);
    await binding.takeScreenshot('uae-pass-birth-date-ios');
    await tester.scrollUntilVisible(
      find.text('1995'),
      -250,
      scrollable: find.descendant(
        of: find.byType(YearPicker),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('1995'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('uae-pass-register'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    final confirmation = find.descendant(
      of: find.byKey(const ValueKey('uae-pass-confirm-password')),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(confirmation);
    await tester.pumpAndSettle();
    await tester.tap(confirmation);
    await tester.pumpAndSettle();
    await tester.enterText(confirmation, 'test-only-password');
    await tester.pumpAndSettle();
    final form = tester
        .widget<ReactiveForm>(find.byType(ReactiveForm).first)
        .formGroup;
    expect(form.control('password').value, 'test-only-password');
    expect(form.control('confirmPassword').value, 'test-only-password');
    expect(
      form.valid,
      isTrue,
      reason: form.controls
          .map((key, value) => MapEntry(key, value.errors))
          .toString(),
    );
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

    getIt<NavigationService>().messengerKey.currentState?.clearSnackBars();
    await tester.pumpAndSettle();
    await getIt<AppRouter>().maybePop();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    unawaited(getIt<AppRouter>().push(UaePassSignUpRoute()));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(UaePassSignUpScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('uae-pass-sign-up-ios-ar-dark');
  });
}
