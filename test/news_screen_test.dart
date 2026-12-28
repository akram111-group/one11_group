import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/news/domain/entities/news_catalogue.dart';
import 'package:one11_group/features/news/domain/repositories/news_repository.dart';
import 'package:one11_group/features/news/presentation/blocs/news_list/news_list_bloc.dart';
import 'package:one11_group/features/news/presentation/screens/news_screen.dart';
import 'package:one11_group/features/news/presentation/widgets/news_filters.dart';
import 'package:one11_group/features/news/presentation/widgets/news_styles.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/news_fixture.dart';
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
  }) async {
    final repo = fixture ?? NewsFixture();
    await pumpAuthApp(
      tester,
      route: const NewsRoute(),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<NewsRepository>();
        getIt.registerSingleton<NewsRepository>(repo);
      },
    );
    await tester.runAsync(
      () => Future.wait([
        for (final article in repo.catalogue.articles)
          precacheImage(
            AssetImage(article.image!.path),
            tester.element(find.byType(NewsScreen)),
          ),
      ]),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  Finder article(String id) => find.byKey(ValueKey('news-article-$id'));
  Finder getScroll() => find
      .descendant(
        of: find.byKey(const ValueKey('news-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  Future<void> reveal(WidgetTester tester, Finder target) async {
    final position = tester.state<ScrollableState>(getScroll()).position;
    for (var i = 0; target.evaluate().isEmpty && i < 100; i++) {
      position.jumpTo(
        (position.pixels + 240).clamp(0, position.maxScrollExtent),
      );
      await tester.pumpAndSettle();
    }
    expect(target, findsOneWidget);
    await Scrollable.ensureVisible(tester.element(target), alignment: 1);
    await tester.pumpAndSettle();
  }

  Future<void> filter(WidgetTester tester, String id) async {
    tester.state<ScrollableState>(getScroll()).position.jumpTo(0);
    await tester.pumpAndSettle();
    final chip = find.byKey(ValueKey('news-filter-$id'));
    if (chip.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        chip,
        id == 'all' ? -140 : 140,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('news-filters')),
          matching: find.byType(Scrollable),
        ),
      );
    }
    await Scrollable.ensureVisible(tester.element(chip));
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  for (final language in LanguageEnum.values) {
    testWidgets(
      'live News labels and flags use the selected language $language',
      (tester) async {
        await open(tester, language: language);
        final context = tester.element(find.byType(NewsScreen));
        const country = NewsCategory(id: '85', name: 'Grenada');
        const topic = NewsCategory(id: '17', name: 'Residency');
        final expected = language == LanguageEnum.arabic
            ? 'غرينادا'
            : 'Grenada';
        String label(NewsCategory value) => NewsStyles.articleCategory(
          context,
          NewsArticle(
            id: '426',
            category: value,
            publishedAt: DateTime(2026),
            title: 'Title',
            arabicTitle: '',
            image: null,
          ),
        );
        expect(NewsStyles.category(context, country), expected);
        expect(label(country), '🇬🇩 $expected');
        expect(label(topic), 'Residency');
        expect(
          label(const NewsCategory(id: '99', name: 'UAE')),
          startsWith('🇦🇪 '),
        );
      },
    );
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
          testWidgets('News fits $size $language $theme scale=$scale', (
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
            expect(find.byType(HomeBottomNavigation), findsNothing);
            expect(tester.takeException(), isNull);
            await reveal(tester, article('malta-residency'));
            final card = tester.getRect(article('malta-residency'));
            // Large text may make the whole card taller than the viewport;
            // its end must still scroll above the system safe area.
            expect(card.bottom, lessThanOrEqualTo(size.height - 24 + .5));
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('All original images occupy their intended slots', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final repo = await open(tester);
    for (final item in repo.catalogue.articles) {
      await reveal(tester, article(item.id));
      final image = find.descendant(
        of: article(item.id),
        matching: find.byType(Image),
      );
      expect(tester.widget<Image>(image).image, AssetImage(item.image!.path));
      final rect = tester.getRect(image);
      if (item.featured) {
        expect(rect.width, closeTo(353, .1));
        expect(rect.width / rect.height, closeTo(329.521 / 185.764, .001));
      } else {
        expect(rect.width, 84);
        expect(rect.height, 84);
      }
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('Country filters include offscreen UAE, reset and dates', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('28 Oct 2026'), findsOneWidget);
    await filter(tester, 'canada');
    expect(article('canada-election'), findsOneWidget);
    expect(article('caribbean-funding'), findsNothing);
    await filter(tester, 'unitedArabEmirates');
    expect(article('uae-visa'), findsOneWidget);
    expect(find.textContaining('9 Oct 2026'), findsOneWidget);
    await filter(tester, 'malta');
    expect(article('malta-tax'), findsOneWidget);
    await reveal(tester, article('malta-residency'));
    expect(article('malta-residency'), findsOneWidget);
    await filter(tester, 'all');
    expect(article('caribbean-funding'), findsOneWidget);
  });
  testWidgets('A long News category list builds chips on demand', (
    tester,
  ) async {
    final repo = NewsFixture()
      ..catalogue = NewsCatalogue(
        articles: const [],
        categories: [
          for (var i = 1; i <= 239; i++)
            NewsCategory(id: '$i', name: 'Category $i'),
        ],
      );
    await open(tester, fixture: repo);
    expect(find.byKey(const ValueKey('news-filter-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('news-filter-20')), findsNothing);
    await filter(tester, '20');
    expect(tester.widget<NewsFilters>(find.byType(NewsFilters)).selected, '20');
    expect(repo.calls, 1);
  });

  testWidgets('No All chip or reset action without news categories', (
    tester,
  ) async {
    final repo = NewsFixture()
      ..catalogue = NewsCatalogue(articles: [], categories: []);
    await open(tester, fixture: repo);
    expect(find.byType(NewsFilters), findsNothing);
    expect(find.text('All'), findsNothing);
  });
  testWidgets('Empty country, retry and failed refresh keep selection', (
    tester,
  ) async {
    final repo = NewsFixture()
      ..failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(find.byType(NewsFilters), findsNothing);
    repo.failure = null;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
    await tester.pumpAndSettle();
    await filter(tester, 'canada');
    final bloc = tester.element(find.byType(NewsFilters)).read<NewsListBloc>();
    repo.failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await bloc.refresh();
    await tester.pumpAndSettle();
    expect(article('canada-election'), findsOneWidget);
    expect(
      tester.widget<NewsFilters>(find.byType(NewsFilters)).selected,
      'canada',
    );
    repo.failure = null;
    repo.catalogue = NewsCatalogue(articles: []);
    await bloc.refresh();
    await tester.pumpAndSettle();
    expect(find.text('No news in this category yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Home News shortcut opens listing and Back returns Home', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await pumpAuthApp(tester, route: const HomeRoute());
    final shortcut = find.byKey(const ValueKey('home-shortcut-news'));
    await tester.scrollUntilVisible(
      shortcut,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(shortcut), alignment: .25);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.byType(NewsScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('news-back')));
    await tester.pumpAndSettle();
    expect(find.byType(NewsScreen), findsNothing);
    expect(find.byType(HomeBottomNavigation), findsOneWidget);
  });
}
