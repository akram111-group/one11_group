import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('News source images, country filters, RTL and Back', (
    tester,
  ) async {
    await startFixtureApp();
    final settings = getIt<AppSettings>();
    final language = settings.language, theme = settings.themeMode;
    addTearDown(() async {
      await settings.setLanguage(language);
      await settings.setThemeMode(theme);
    });
    await settings.setLanguage(LanguageEnum.english);
    await settings.setThemeMode(ThemeMode.light);
    unawaited(
      getIt<AppRouter>().replaceAll([const HomeRoute(), const NewsRoute()]),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('news-$platform-en');
    final scroll = find
        .descendant(
          of: find.byKey(const ValueKey('news-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    Future<void> reveal(Finder target) async {
      final position = tester.state<ScrollableState>(scroll).position;
      for (var i = 0; target.evaluate().isEmpty && i < 80; i++) {
        position.jumpTo(
          (position.pixels + 240).clamp(0, position.maxScrollExtent),
        );
        await tester.pumpAndSettle();
      }
      await Scrollable.ensureVisible(tester.element(target));
      await tester.pumpAndSettle();
    }

    Future<void> filter(String id) async {
      tester.state<ScrollableState>(scroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      final chip = find.byKey(ValueKey('news-filter-$id'));
      await reveal(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    await reveal(find.byKey(const ValueKey('news-article-malta-residency')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('news-$platform-bottom');
    await filter('canada');
    expect(
      find.byKey(const ValueKey('news-article-canada-election')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('news-article-caribbean-funding')),
      findsNothing,
    );
    await binding.takeScreenshot('news-$platform-canada');
    await filter('unitedArabEmirates');
    expect(find.byKey(const ValueKey('news-article-uae-visa')), findsOneWidget);
    await filter('all');
    await settings.setLanguage(LanguageEnum.arabic);
    await settings.setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('news-$platform-ar-dark');
    tester.state<ScrollableState>(scroll).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('news-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('news-screen')), findsNothing);
    expect(find.byKey(const ValueKey('home-navigation-bar')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
