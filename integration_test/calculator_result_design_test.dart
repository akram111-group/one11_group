import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/catalogue_design_fixtures.dart';
import 'fixtures/home_reference_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Calculator estimate end-to-end, Back, restart and close', (
    tester,
  ) async {
    await configureInjection('dev');
    addTearDown(resetInjection);
    final fixture = await HomeReferenceFixture.install(authenticated: false);
    addTearDown(fixture.close);
    await installCatalogueDesignFixtures();
    runApp(const App());
    await tester.pumpAndSettle();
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
    unawaited(
      getIt<AppRouter>().replaceAll([const HomeRoute(), CalculatorRoute()]),
    );
    await tester.pumpAndSettle();
    Future<void> tapVisible(String key) async {
      final button = find.byKey(ValueKey(key));
      if (button.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          button,
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await Scrollable.ensureVisible(tester.element(button));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('calculator-review-$platform-programmes');
    await tapVisible('calculator-continue');
    await binding.takeScreenshot('calculator-review-$platform-applicant');
    await tapVisible('calculator-continue');
    for (var i = 0; i < 5; i++) {
      await tapVisible('family-parent-plus');
    }
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('family-parent-count')))
          .data,
      '4',
    );
    expect(find.text('8 people on this application'), findsOneWidget);
    await binding.takeScreenshot('calculator-review-$platform-parents-limit');
    for (var i = 0; i < 5; i++) {
      await tapVisible('family-parent-minus');
    }
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('family-parent-count')))
          .data,
      '0',
    );
    expect(find.text('4 people on this application'), findsOneWidget);
    await binding.takeScreenshot('calculator-review-$platform-household');
    await tapVisible('calculator-continue');
    expect(find.text(r'$372,500'), findsOneWidget);
    await binding.takeScreenshot('calculator-result-$platform-en');
    await tapVisible('calculator-result-back');
    expect(find.text('3 of 3'), findsOneWidget);
    await tapVisible('family-parent-plus');
    await tapVisible('calculator-continue');
    expect(
      find.byKey(const ValueKey('calculator-estimate-unavailable')),
      findsOneWidget,
    );
    expect(find.text(r'$372,500'), findsNothing);
    await tapVisible('calculator-result-back');
    await tapVisible('family-parent-minus');
    await tapVisible('calculator-continue');
    expect(find.text(r'$372,500'), findsOneWidget);
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot('calculator-result-$platform-ar-dark');
    settings.add(SettingsLanguageChanged(LanguageEnum.english));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.light));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await tapVisible('calculator-result-back');
    await tapVisible('family-parent-plus');
    await tapVisible('calculator-continue');
    expect(
      find.byKey(const ValueKey('calculator-estimate-unavailable')),
      findsOneWidget,
    );
    await tapVisible('calculator-restart');
    expect(find.text('1 of 3'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tapVisible('calculator-continue');
    }
    expect(find.text(r'$372,500'), findsOneWidget);
    await tapVisible('calculator-result-close');
    expect(
      getIt<AppRouter>().current.name,
      anyOf(HomeRoute.name, HomeOverviewRoute.name),
    );
    expect(tester.takeException(), isNull);
  });
}
