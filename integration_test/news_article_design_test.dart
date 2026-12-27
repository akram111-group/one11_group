import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/news/domain/repositories/news_bookmarks_repository.dart';
import 'package:one11_group/features/news/presentation/widgets/news_article_hero.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/news_actions_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Article source, bookmark, advisor draft and return to listing', (
    tester,
  ) async {
    await startFixtureApp();
    await getIt.unregister<NewsBookmarksRepository>();
    getIt.registerSingleton<NewsBookmarksRepository>(NewsBookmarksFixture());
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
      getIt<AppRouter>().replaceAll([const HomeRoute(), const NewsRoute()]),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('news-article-caribbean-funding')),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('news-article-$platform-en');
    await tester.tap(find.byKey(const ValueKey('news-article-save')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NewsArticleHero>(find.byType(NewsArticleHero)).saved,
      isTrue,
    );
    final scroll = find
        .descendant(
          of: find.byKey(const ValueKey('news-article-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    tester
        .state<ScrollableState>(scroll)
        .position
        .jumpTo(tester.state<ScrollableState>(scroll).position.maxScrollExtent);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('news-article-$platform-bottom');
    await tester.tap(find.byKey(const ValueKey('news-article-advisor')));
    await tester.pumpAndSettle();
    final message = find.descendant(
      of: find.byKey(const ValueKey('support-message')),
      matching: find.byType(EditableText),
    );
    expect(
      tester.widget<EditableText>(message).controller.text,
      contains('Caribbean projects'),
    );
    await getIt<AppRouter>().maybePop();
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(scroll).position.jumpTo(0);
    await tester.pumpAndSettle();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot('news-article-$platform-ar-dark');
    await tester.tap(find.byKey(const ValueKey('news-article-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('news-screen')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
