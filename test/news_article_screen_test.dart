import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/features/news/domain/repositories/news_repository.dart';
import 'package:one11_group/features/news/domain/repositories/news_bookmarks_repository.dart';
import 'package:one11_group/features/news/presentation/screens/news_article_screen.dart';
import 'package:one11_group/features/news/presentation/widgets/news_article_hero.dart';
import 'package:one11_group/features/news/presentation/widgets/news_filters.dart';
import 'package:one11_group/features/news/domain/entities/news_catalogue.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/news_fixture.dart';
import '../integration_test/fixtures/news_actions_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<NewsFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    NewsFixture? fixture,
    NewsShareFixture? share,
    NewsBookmarksFixture? bookmarks,
    String id = 'caribbean-funding',
  }) async {
    final repo = fixture ?? NewsFixture();
    await pumpAuthApp(
      tester,
      route: NewsArticleRoute(articleId: id),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<NewsRepository>();
        getIt.registerSingleton<NewsRepository>(repo);
        await getIt.unregister<AppShareUtils>();
        getIt.registerSingleton<AppShareUtils>(share ?? NewsShareFixture());
        if (bookmarks != null) {
          await getIt.unregister<NewsBookmarksRepository>();
          getIt.registerSingleton<NewsBookmarksRepository>(bookmarks);
        }
      },
    );
    if (repo.failure == null && id == 'caribbean-funding') {
      await tester.runAsync(
        () => precacheImage(
          AssetImage(repo.catalogue.articles.first.image.path),
          tester.element(find.byType(NewsArticleScreen)),
        ),
      );
      await tester.pumpAndSettle();
    }
    return repo;
  }

  final scroll = find
      .descendant(
        of: find.byKey(const ValueKey('news-article-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  Future<void> end(WidgetTester tester) async {
    final position = tester.state<ScrollableState>(scroll).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
  }

  Future<void> top(WidgetTester tester) async {
    tester.state<ScrollableState>(scroll).position.jumpTo(0);
    await tester.pumpAndSettle();
  }

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets('Article fits $size $language $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetPadding();
              tester.view.resetViewPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            expect(tester.takeException(), isNull);
            final hero = find.byType(NewsArticleHero);
            final image = find.descendant(
              of: hero,
              matching: find.byType(Image),
            );
            final rect = tester.getRect(image);
            expect(rect.width / rect.height, closeTo(366.86 / 275.378, .001));
            expect(
              find.byKey(const ValueKey('news-article-save')).hitTestable(),
              findsOneWidget,
            );
            await end(tester);
            expect(
              find.byKey(const ValueKey('news-article-advisor')).hitTestable(),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            final button = tester.getRect(
              find.byKey(const ValueKey('news-article-advisor')),
            );
            expect(button.bottom, lessThanOrEqualTo(size.height - 24 + .5));
          });
        }
      }
    }
  }
  testWidgets('Save persists when reopening and removes the same article', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('news-article-save')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NewsArticleHero>(find.byType(NewsArticleHero)).saved,
      isTrue,
    );
    expect(
      (await getIt<NewsBookmarksRepository>().isSaved(
        'caribbean-funding',
      )).getOrElse(() => false),
      isTrue,
    );
    getIt<AppRouter>().maybePop();
    await tester.pumpAndSettle();
    unawaited(
      getIt<AppRouter>().push(NewsArticleRoute(articleId: 'caribbean-funding')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<NewsArticleHero>(find.byType(NewsArticleHero)).saved,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('news-article-save')));
    await tester.pumpAndSettle();
    expect(
      (await getIt<NewsBookmarksRepository>().isSaved(
        'caribbean-funding',
      )).getOrElse(() => true),
      isFalse,
    );
    await getIt<NewsBookmarksRepository>().setSaved('malta-tax', true);
    expect(
      (await getIt<NewsBookmarksRepository>().isSaved(
        'malta-tax',
      )).getOrElse(() => false),
      isTrue,
    );
    expect(
      (await getIt<NewsBookmarksRepository>().isSaved(
        'caribbean-funding',
      )).getOrElse(() => true),
      isFalse,
    );
  });
  testWidgets('Failed save retains actual saved state', (tester) async {
    final bookmarks = NewsBookmarksFixture()..fail = true;
    await open(tester, bookmarks: bookmarks);
    await tester.tap(find.byKey(const ValueKey('news-article-save')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NewsArticleHero>(find.byType(NewsArticleHero)).saved,
      isFalse,
    );
    bookmarks.fail = false;
    await tester.tap(find.byKey(const ValueKey('news-article-save')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NewsArticleHero>(find.byType(NewsArticleHero)).saved,
      isTrue,
    );
  });
  testWidgets('Share uses the selected article and prevents duplicate sheets', (
    tester,
  ) async {
    final share = NewsShareFixture()..pending = Completer<ShareResult>();
    final repo = await open(tester, share: share);
    await tester.tap(find.byKey(const ValueKey('news-article-share')));
    await tester.pumpAndSettle();
    expect(share.calls, 1);
    expect(share.text, contains(repo.catalogue.articles.first.title));
    expect(share.text, contains('28 Oct 2026'));
    await tester.tap(find.byKey(const ValueKey('news-article-share')));
    await tester.pumpAndSettle();
    expect(share.calls, 1);
    share.pending!.complete(
      const ShareResult('dismissed', ShareResultStatus.dismissed),
    );
    await tester.pumpAndSettle();
    share.pending = null;
    share.fail = true;
    await tester.tap(find.byKey(const ValueKey('news-article-share')));
    await tester.pumpAndSettle();
    expect(share.calls, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Advisor opens an editable Support draft with article context', (
    tester,
  ) async {
    final repo = await open(tester);
    await end(tester);
    await tester.tap(find.byKey(const ValueKey('news-article-advisor')));
    await tester.pumpAndSettle();
    expect(find.byType(SupportScreen), findsOneWidget);
    final input = find.descendant(
      of: find.byKey(const ValueKey('support-message')),
      matching: find.byType(EditableText),
    );
    expect(
      tester.widget<EditableText>(input).controller.text,
      contains(repo.catalogue.articles.first.title),
    );
    getIt<AppRouter>().maybePop();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('news-article-advisor')).hitTestable(),
      findsOneWidget,
    );
  });
  testWidgets(
    'Listing selection opens the correct article and retains filter on Back',
    (tester) async {
      await pumpAuthApp(tester, route: const NewsRoute());
      final chip = find.byKey(const ValueKey('news-filter-canada'));
      await Scrollable.ensureVisible(tester.element(chip));
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('news-article-canada-election')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<NewsArticleScreen>(find.byType(NewsArticleScreen))
            .articleId,
        'canada-election',
      );
      expect(
        find.byKey(const ValueKey('news-article-paragraph-0')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('news-article-back')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NewsFilters>(find.byType(NewsFilters)).selected,
        NewsCountry.canada,
      );
    },
  );
  testWidgets(
    'Article error retries, unknown ID does not display another story',
    (tester) async {
      final repo = NewsFixture()
        ..failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
      await open(tester, fixture: repo);
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      repo.failure = null;
      tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('news-article-paragraph-0')),
        findsOneWidget,
      );
      expect((await repo.getArticle('unknown')).isLeft(), isTrue);
    },
  );
  testWidgets('Status icons switch from light on hero to dark on page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await open(tester);
    AnnotatedRegion<SystemUiOverlayStyle> overlay() => tester.widget(
      find
          .descendant(
            of: find.byType(NewsArticleScreen),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(overlay().value.statusBarIconBrightness, Brightness.light);
    await end(tester);
    expect(overlay().value.statusBarIconBrightness, Brightness.dark);
    await top(tester);
    expect(overlay().value.statusBarIconBrightness, Brightness.light);
  });
  testWidgets(
    'Rotation preserves article and saved state with tablet status contrast',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('news-article-save')));
      await tester.pumpAndSettle();
      for (final size in [
        const Size(852, 393),
        const Size(768, 1024),
        const Size(393, 852),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(
          tester.widget<NewsArticleHero>(find.byType(NewsArticleHero)).saved,
          isTrue,
        );
        final overlay = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find
              .descendant(
                of: find.byType(NewsArticleScreen),
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              )
              .first,
        );
        expect(
          overlay.value.statusBarIconBrightness,
          size.width > 480 ? Brightness.dark : Brightness.light,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
