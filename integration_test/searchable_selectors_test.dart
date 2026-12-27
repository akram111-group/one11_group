import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import 'package:one11_group/features/auth/domain/entities/dialing_country.dart';
import 'package:one11_group/injection.dart';
import 'app_design_audit_test.dart' show AppDesignAuditBinding;
import 'fixtures/fixture_app.dart';

void main() {
  final binding = AppDesignAuditBinding();
  final platform = Platform.isAndroid ? 'android' : 'ios';
  testWidgets(
    'Searchable country selectors: bilingual names, prefixes, clear and selection',
    (tester) async {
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
      settings.add(SettingsLanguageChanged(LanguageEnum.english));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.light));
      await settings.stream.first;
      final router = getIt<AppRouter>();
      unawaited(router.replaceAll([SignInRoute()]));
      await tester.pumpAndSettle();
      final countryField = find.byType(BaseReactiveDropDown<DialingCountry>);
      await tester.ensureVisible(countryField);
      await tester.tap(countryField);
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('selection-search'));
      await tester.enterText(search, '966');
      await tester.pumpAndSettle();
      expect(find.textContaining('Saudi Arabia'), findsOneWidget);
      await binding.takeScreenshot('country-prefix-search-$platform-en');
      await tester.tap(find.textContaining('Saudi Arabia'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BaseReactiveDropDown<DialingCountry>>(countryField)
            .control
            .value,
        DialingCountry.saudiArabia,
      );
      unawaited(router.replaceAll([VisaRoute()]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('visa-destination')));
      await tester.pumpAndSettle();
      await tester.enterText(search, 'not-a-country');
      await tester.pumpAndSettle();
      expect(find.text('No matching options found.'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      await tester.enterText(search, 'united kingdom');
      await tester.pumpAndSettle();
      await binding.takeScreenshot('visa-country-search-$platform-en');
      await tester.tap(find.byKey(const ValueKey('visa-choice-GB')));
      await tester.pumpAndSettle();
      expect(find.text('United Kingdom'), findsOneWidget);
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('visa-destination')));
      await tester.pumpAndSettle();
      await tester.enterText(search, 'الهند');
      await tester.pumpAndSettle();
      await binding.takeScreenshot('visa-country-search-$platform-ar-dark');
      await tester.tap(find.byKey(const ValueKey('visa-choice-IN')));
      await tester.pumpAndSettle();
      expect(find.text('الهند'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
