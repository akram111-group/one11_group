import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  setUpAll(loadAuthFonts);
  late HomeBackendFixture fixture;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    fixture = HomeBackendFixture();
  });
  tearDown(() async {
    await resetInjection();
    fixture.close();
  });
  final search = find.descendant(
    of: find.byKey(const ValueKey('home-search')),
    matching: find.byType(EditableText),
  );
  Future<void> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    bool settleRoute = true,
  }) async {
    await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      language: language,
      theme: theme,
      afterInjection: fixture.install,
      settleRoute: settleRoute,
    );
  }

  Future<void> query(WidgetTester tester, String value) async {
    await tester.ensureVisible(search);
    await tester.enterText(search, value);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  for (final source in ['Quick Access', 'search']) {
    testWidgets('Visa Information from Home $source opens the checker', (
      tester,
    ) async {
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'services': [
          HomeFixtureAdapter.service(
            123,
            'visa-information',
            'Visa Information',
            'معلومات التأشيرة',
          ),
        ],
        'pagination': {'page': 1, 'limit': 10, 'total': 1, 'has_more': false},
      });
      await open(tester);
      if (source == 'search') {
        await query(tester, 'visa');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(fixture.adapter.requests.last.queryParameters['search'], 'visa');
      }
      final item = find.text('Visa Information');
      await Scrollable.ensureVisible(tester.element(item), alignment: .42);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, VisaRoute.name);
      expect(find.byKey(const ValueKey('visa-check')), findsOneWidget);
    });
  }

  testWidgets(
    'Quick Access shows each cached backend illustration above its panel',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'services': [
          for (final row in HomeFixtureAdapter.cards)
            {
              ...row,
              'mobile_image': 'https://cdn.example.com/${row['id']}.webp',
              'image': 'https://cdn.example.com/fallback.webp',
            },
        ],
      });
      await open(tester, settleRoute: false);
      final first = find.byKey(const ValueKey('home-service-citizenship'));
      for (var i = 0; i < 20 && first.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(first, findsOneWidget);
      const keys = ['citizenship', 'attestation', 'realEstate', 'visa'];
      for (final (i, key) in keys.indexed) {
        final card = find.byKey(ValueKey('home-service-$key'));
        final image = find.descendant(of: card, matching: find.byType(Image));
        expect(tester.widget<Image>(image).fit, BoxFit.contain);
        final provider = tester.widget<Image>(image).image as ResizeImage;
        expect(provider.policy, ResizeImagePolicy.fit);
        final cached = provider.imageProvider as CachedNetworkImageProvider;
        expect(
          cached.url,
          'https://cdn.example.com/${HomeFixtureAdapter.cards[i]['id']}.webp',
        );
        expect(cached.cacheKey, cached.url);
        final panel = tester.getRect(
          find.byKey(ValueKey('home-service-panel-$key')),
        );
        expect(tester.getRect(image).bottom, lessThanOrEqualTo(panel.top));
      }
      expect(fixture.adapter.requests.single.queryParameters, {
        'quick_access': 1,
        'limit': 4,
      });
      expect(find.text('12 programmes'), findsNothing);
      expect(find.text('40+ destinations'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'assigned services fall back to image when mobile_image is absent',
    (tester) async {
      const url = 'https://cdn.example.com/assigned.webp';
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'services': [
          {
            ...HomeFixtureAdapter.service(111, 'assigned', 'Assigned', 'خدمة'),
            'image': url,
          },
        ],
      });
      await open(tester, settleRoute: false);
      final card = find.byKey(const ValueKey('home-service-api-111'));
      for (var i = 0; i < 20 && card.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final image = find.descendant(of: card, matching: find.byType(Image));
      expect(tester.widget<Image>(image).fit, BoxFit.contain);
      final provider = tester.widget<Image>(image).image as ResizeImage;
      expect(provider.policy, ResizeImagePolicy.fit);
      final cached = provider.imageProvider as CachedNetworkImageProvider;
      expect(cached.url, url);
      expect(cached.cacheKey, cached.url);
      final panel = find.byKey(const ValueKey('home-service-panel-api-111'));
      expect(
        tester.getRect(image).bottom,
        lessThanOrEqualTo(tester.getRect(panel).top),
      );
    },
  );

  testWidgets(
    'real client populates public Home; backend search includes services outside quick access',
    (tester) async {
      await open(tester);
      expect(
        find.byKey(const ValueKey('home-service-citizenship')),
        findsOneWidget,
      );
      expect(fixture.adapter.requests.single.queryParameters, {
        'quick_access': 1,
        'limit': 4,
      });
      await query(tester, 'passport');
      expect(find.text('Passport Renewal 100'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-service-citizenship')),
        findsNothing,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final more = find.byKey(const ValueKey('home-search-more'));
      await tester.ensureVisible(more);
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Passport Renewal 110'), findsOneWidget);
      expect(find.text('Passport Renewal 109'), findsOneWidget);
      expect(more, findsNothing);
      await query(tester, '');
      expect(
        find.byKey(const ValueKey('home-service-citizenship')),
        findsOneWidget,
      );
      expect(fixture.adapter.requests, hasLength(3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('search failure retries and empty results clear', (tester) async {
    await open(tester);
    fixture.adapter.failSearch = true;
    await query(tester, 'passport');
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    fixture.adapter.failSearch = false;
    final retry = find.text('Try again');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-service-api-100')), findsOneWidget);
    await query(tester, 'empty');
    expect(find.text('No matching services found.'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-service-api-100')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pull-to-refresh bypasses cache and preserves loaded Home after failure',
    (tester) async {
      await open(tester);
      fixture.adapter.failHome = true;
      final refresh = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();
      await refresh;
      await tester.pumpAndSettle();
      expect(fixture.adapter.requests.last.queryParameters['fresh'], 1);
      expect(
        find.byKey(const ValueKey('home-service-citizenship')),
        findsOneWidget,
      );
      expect(find.byType(BaseErrorWidget), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );

  for (final language in LanguageEnum.values) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      for (final size in [const Size(280, 653), const Size(568, 320)]) {
        testWidgets(
          'API long titles and missing images fit $size $language $theme at large text',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = 3;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
              'services': [
                HomeFixtureAdapter.service(
                  111,
                  'unknown-service',
                  'A longer service title supplied by the backend for a new programme',
                  'عنوان خدمة طويل مقدم من الخادم لبرنامج جديد يتضمن تفاصيل إضافية',
                ),
              ],
            });
            await open(tester, language: language, theme: theme);
            final scroll = tester.state<ScrollableState>(
              find.byType(Scrollable).first,
            );
            scroll.position.jumpTo(scroll.position.maxScrollExtent);
            await tester.pumpAndSettle();
            final card = find.byKey(const ValueKey('home-service-api-111'));
            expect(card, findsOneWidget);
            expect(
              tester
                  .getRect(
                    find.byKey(const ValueKey('home-service-panel-api-111')),
                  )
                  .top,
              greaterThanOrEqualTo(tester.getRect(card).top),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
