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
  testWidgets('Services catalogue, filters, query, tabs and Visa navigation', (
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
    unawaited(
      getIt<AppRouter>().replaceAll([
        const HomeRoute(children: [ServicesRoute()]),
      ]),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('services-$platform-en');
    final vertical = find
        .descendant(
          of: find.byKey(const ValueKey('services-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    Future<void> reveal(Finder target) async {
      final position = tester.state<ScrollableState>(vertical).position;
      for (var i = 0; target.evaluate().isEmpty && i < 80; i++) {
        position.jumpTo(
          (position.pixels + 300).clamp(0, position.maxScrollExtent),
        );
        await tester.pump();
      }
      await Scrollable.ensureVisible(tester.element(target));
      await tester.pumpAndSettle();
    }

    Future<void> filter(String id) async {
      tester.state<ScrollableState>(vertical).position.jumpTo(0);
      await tester.pumpAndSettle();
      final chip = find.byKey(ValueKey('services-filter-$id'));
      await reveal(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    final last = find.byKey(
      const ValueKey('catalogue-service-technology-media'),
    );
    await reveal(last);
    expect(
      tester.getRect(last).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const ValueKey('home-navigation-bar'))).top,
      ),
    );
    await binding.takeScreenshot('services-$platform-bottom');
    await filter('documents');
    await binding.takeScreenshot('services-$platform-documents');
    final search = find.descendant(
      of: find.byKey(const ValueKey('services-search')),
      matching: find.byType(EditableText),
    );
    await reveal(search);
    await tester.enterText(search, 'translation');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('catalogue-service-translation')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('catalogue-service-attestation')),
      findsNothing,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('services-search')),
        matching: find.byType(IconButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(search).controller.text, '');
    await filter('all');
    final visa = find.byKey(
      const ValueKey('catalogue-service-visa-information'),
    );
    await reveal(visa);
    await tester.tap(visa);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('visa-passport')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('visa-back')));
    await tester.pumpAndSettle();
    await filter('legal');
    await reveal(last);
    final offset = tester.state<ScrollableState>(vertical).position.pixels;
    await tester.tap(find.byKey(const ValueKey('home-nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-nav-services')));
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(vertical).position.pixels, offset);
    await filter('all');
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot('services-$platform-ar-dark');
    await reveal(last);
    await binding.takeScreenshot('services-$platform-ar-dark-bottom');
    expect(tester.takeException(), isNull);
  });
}
