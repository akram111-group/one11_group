import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Calculator applicant native controls, back retention and RTL', (
    tester,
  ) async {
    await startFixtureApp();
    final settings = getIt<SettingsBloc>();
    final language = settings.language, theme = settings.themeMode;
    addTearDown(() async {
      settings.add(SettingsLanguageChanged(language));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(theme));
      await settings.stream.first;
    });
    settings.add(SettingsLanguageChanged(LanguageEnum.english));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.light));
    await settings.stream.first;
    unawaited(getIt<AppRouter>().push(CalculatorRoute()));
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey('calculator-continue'));
    if (next.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        next,
        250,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await Scrollable.ensureVisible(tester.element(next));
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('38'), findsOneWidget);
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('calculator-applicant-$platform-en');
    await tester.tap(find.byKey(const ValueKey('calculator-age-plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calculator-nationality')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nationality-QA')));
    await tester.pumpAndSettle();
    expect(find.text('Qatar'), findsOneWidget);
    expect(find.text('39'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calculator-back')));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(next));
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Qatar'), findsOneWidget);
    expect(find.text('39'), findsOneWidget);
    await binding.takeScreenshot('calculator-applicant-$platform-retained');
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot('calculator-applicant-$platform-ar-dark');
    expect(tester.takeException(), isNull);
  });
}
