import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/presentation/screens/calculator_applicant_screen.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Citizenship programme, picker and all country sections', (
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
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    final platform = Platform.isIOS ? 'ios' : 'android';
    Future<void> capture(String name) async {
      await binding.reassembleApplication();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      await Scrollable.ensureVisible(tester.element(target), alignment: .3);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    ScrollPosition position(bool country) => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(
                  ValueKey(
                    country
                        ? 'citizenship-country-screen'
                        : 'citizenship-screen',
                  ),
                ),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    for (final rtl in [false, true]) {
      settings.add(
        SettingsLanguageChanged(
          rtl ? LanguageEnum.arabic : LanguageEnum.english,
        ),
      );
      await settings.stream.first;
      settings.add(
        SettingsThemeChanged(rtl ? ThemeMode.dark : ThemeMode.light),
      );
      await settings.stream.first;
      unawaited(
        getIt<AppRouter>().replaceAll([
          const HomeRoute(),
          const CitizenshipRoute(),
        ]),
      );
      await tester.pumpAndSettle();
      position(false).jumpTo(0);
      await tester.pumpAndSettle();
      final suffix = '$platform-${rtl ? 'ar-dark' : 'en'}';
      await capture('citizenship-landing-$suffix');
      position(false).jumpTo(position(false).maxScrollExtent);
      await tester.pumpAndSettle();
      await capture('citizenship-programme-sections-$suffix');
      await tap('citizenship-primary-action');
      await capture('citizenship-country-picker-$suffix');
      await tap('citizenship-country-antigua-barbuda');
      expect(
        find.byKey(const ValueKey('citizenship-country-screen')),
        findsOneWidget,
      );
      await capture('citizenship-overview-$suffix');
      position(true).jumpTo(position(true).maxScrollExtent / 2);
      await tester.pumpAndSettle();
      await capture('citizenship-country-facts-$suffix');
      position(true).jumpTo(position(true).maxScrollExtent);
      await tester.pumpAndSettle();
      await capture('citizenship-investment-eligibility-$suffix');
      for (final tab in ['steps', 'documents']) {
        await tap('citizenship-tab-$tab');
        await capture('citizenship-$tab-$suffix');
        position(true).jumpTo(position(true).maxScrollExtent);
        await tester.pumpAndSettle();
        await capture('citizenship-$tab-bottom-$suffix');
      }
      await tap('citizenship-estimate');
      expect(
        tester
            .widget<CalculatorApplicantScreen>(
              find.byType(CalculatorApplicantScreen),
            )
            .programme
            .id,
        'antigua-barbuda',
      );
      await tap('calculator-back');
      expect(
        find.byKey(const ValueKey('citizenship-country-screen')),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
