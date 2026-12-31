import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_programme.dart';
import 'package:one11_group/features/calculator/presentation/widgets/calculator_programme_card.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Calculator step one native selection and typed Continue handoff',
    (tester) async {
      await startFixtureApp();
      final settings = getIt<SettingsBloc>();
      final language = settings.language;
      final theme = settings.themeMode;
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
      List<CalculatorProgramme>? chosen;
      unawaited(
        getIt<AppRouter>().push(
          CalculatorRoute(onContinue: (programme) => chosen = programme),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
      final platform = Platform.isIOS ? 'ios' : 'android';
      expect(find.byType(CalculatorProgrammeCard), findsNWidgets(4));
      expect(find.text('1 of 3'), findsOneWidget);
      await binding.takeScreenshot('calculator-$platform-en');
      final antigua = find.byKey(
        const ValueKey('calculator-programme-antigua-barbuda'),
      );
      await Scrollable.ensureVisible(tester.element(antigua), alignment: 0.3);
      await tester.pumpAndSettle();
      await tester.tap(antigua);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('calculator-$platform-selected-antigua');
      final button = find.byKey(const ValueKey('calculator-continue'));
      if (button.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          button,
          250,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await Scrollable.ensureVisible(tester.element(button));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(chosen!.map((p) => p.id), ['st-kitts-nevis', 'antigua-barbuda']);
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('calculator-$platform-ar-dark');
      expect(tester.takeException(), isNull);
    },
  );
}
