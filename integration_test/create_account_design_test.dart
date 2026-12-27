import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/routes/navigation_service.dart';
import 'package:one11_group/features/auth/presentation/screens/create_account_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'fixtures/registration_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native registration navigation, keyboard and Arabic layout', (
    tester,
  ) async {
    await application.main();
    await tester.pumpAndSettle();
    final registration = await RegistrationFixture.install();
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
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('create-account-ios-en');

    for (final entry in {
      'name': 'Alex',
      'last-name': 'Demo',
      'phone': '501234567',
      'email': 'demo@example.com',
      'password': 'TestOnly123',
      'confirm-password': 'TestOnly123',
    }.entries) {
      final input = find.descendant(
        of: find.byKey(ValueKey('create-account-${entry.key}')),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(input);
      await tester.pumpAndSettle();
      await tester.tap(input);
      await tester.enterText(input, entry.value);
      await tester.pumpAndSettle();
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final birthDate = find.byKey(const ValueKey('create-account-birth-date'));
    await tester.ensureVisible(birthDate);
    await tester.pumpAndSettle();
    await tester.tap(birthDate);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('1990'),
      -250,
      scrollable: find.descendant(
        of: find.byType(YearPicker),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('1990'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('create-account-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text('Account created. Please sign in to verify your account.'),
      findsOneWidget,
    );
    expect(registration.calls, 1);
    expect(registration.last!.firstName, 'Alex');
    expect(registration.last!.lastName, 'Demo');
    expect(registration.last!.dateOfBirth.year, 1990);
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
    expect(tester.takeException(), isNull);

    getIt<NavigationService>().messengerKey.currentState?.clearSnackBars();
    await tester.pumpAndSettle();
    await getIt<AppRouter>().maybePop();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    unawaited(getIt<AppRouter>().push(CreateAccountRoute()));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(CreateAccountScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('create-account-ios-ar-dark');
  });
}
