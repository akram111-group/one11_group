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
  testWidgets(
    'Calculator family navigation, counters and full Back retention',
    (tester) async {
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
      Future<void> next() async {
        final button = find.byKey(const ValueKey('calculator-continue'));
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
      }

      await next();
      expect(find.text('2 of 3'), findsOneWidget);
      await next();
      expect(find.text('3 of 3'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      if (Platform.isAndroid) {
        await binding.convertFlutterSurfaceToImage();
      }
      final platform = Platform.isIOS ? 'ios' : 'android';
      await binding.takeScreenshot('calculator-household-$platform-en');
      expect(find.text('4 people on this application'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('family-parent-plus')));
      await tester.pumpAndSettle();
      expect(find.text('5 people on this application'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('calculator-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('calculator-back')));
      await tester.pumpAndSettle();
      await next();
      await next();
      expect(find.text('5 people on this application'), findsOneWidget);
      await binding.takeScreenshot('calculator-household-$platform-retained');
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await binding.takeScreenshot('calculator-household-$platform-ar-dark');
      expect(tester.takeException(), isNull);
    },
  );
}
