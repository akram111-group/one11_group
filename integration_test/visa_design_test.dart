import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Visa selectors, optional residency, typed check and RTL', (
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
    VisaCheckRequest? request;
    unawaited(
      getIt<AppRouter>().push(VisaRoute(onCheck: (value) => request = value)),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('visa-$platform-en');
    Future<void> choose(String field, String id) async {
      await tester.tap(find.byKey(ValueKey('visa-$field')));
      await tester.pumpAndSettle();
      final item = find.byKey(ValueKey('visa-choice-$id'));
      await Scrollable.ensureVisible(tester.element(item));
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await choose('residency', 'AE');
    await binding.takeScreenshot('visa-$platform-residency');
    await choose('residency', 'none');
    await choose('passport', 'IN');
    await choose('destination', 'QA');
    final check = find.byKey(const ValueKey('visa-check'));
    await Scrollable.ensureVisible(tester.element(check));
    await tester.pumpAndSettle();
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(request!.passport.id, 'IN');
    expect(request!.destination.id, 'QA');
    expect(request!.residencyPermit, isNull);
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot('visa-$platform-ar-dark');
    expect(tester.takeException(), isNull);
  });
}
