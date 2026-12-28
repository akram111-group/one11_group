import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/presentation/widgets/base_svg_icon.dart';
import 'package:one11_group/core/theme/app_colors.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/home/data/datasources/local/home_design_content.dart';
import 'package:one11_group/features/home/data/repositories/design_home_repository.dart';
import 'package:one11_group/features/home/domain/entities/home_overview.dart';
import 'package:one11_group/features/home/domain/repositories/home_repository.dart';
import 'package:one11_group/features/home/presentation/blocs/home/home_bloc.dart';
import 'package:one11_group/features/home/presentation/home_destination.dart';
import 'package:one11_group/features/home/presentation/widgets/home_hero_section.dart';
import 'package:one11_group/features/home/presentation/screens/home_screen.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/auth_harness.dart';

class _Repository implements HomeRepository {
  final requests = <Completer<Either<Failure, HomeOverview>>>[];
  @override
  Future<Either<Failure, HomeServicePage>> searchServices(
    String query, {
    int page = 1,
    Future<void>? cancelled,
  }) => DesignHomeRepository(
    HomeDesignContent(),
  ).searchServices(query, page: page);

  @override
  Future<Either<Failure, HomeOverview>> getOverview({bool fresh = false}) {
    final request = Completer<Either<Failure, HomeOverview>>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  final search = find.descendant(
    of: find.byKey(const ValueKey('home-search')),
    matching: find.byType(EditableText),
  );

  Future<GlobalKey> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    HomeRepository? repository,
  }) async {
    final key = await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      language: language,
      theme: theme,
      settleRoute: repository == null,
      afterInjection: repository == null
          ? null
          : () async {
              await getIt.unregister<HomeRepository>();
              getIt.registerSingleton<HomeRepository>(repository);
            },
    );
    if (repository == null) {
      await tester.runAsync(() async {
        final context = tester.element(find.byType(HomeScreen));
        await Future.wait(
          [
            Assets.icons.png.home.headerLogo,
            Assets.icons.png.home.skyline,
          ].map((asset) => precacheImage(asset.provider(), context)),
        );
      });
      await tester.pumpAndSettle();
    }
    return key;
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    if (!const bool.fromEnvironment('SAVE_HOME_PREVIEWS')) return;
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final snapshot = await boundary.toImage();
      final data = await snapshot.toByteData(format: ui.ImageByteFormat.png);
      final file = File('tmp/home-review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      snapshot.dispose();
    });
  }

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(360, 640),
    const Size(393, 852),
    const Size(412, 915),
    const Size(568, 320),
    const Size(852, 393),
    const Size(600, 960),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1366, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets('Home fits $size ${language.code} $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            final key = await open(tester, language: language, theme: theme);
            expect(tester.takeException(), isNull);
            expect(
              Directionality.of(tester.element(find.byType(HomeScreen))),
              language == LanguageEnum.arabic
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            final nav = find.byType(HomeBottomNavigation);
            expect(tester.getRect(nav).left, greaterThanOrEqualTo(0));
            expect(tester.getRect(nav).right, lessThanOrEqualTo(size.width));
            if (size == const Size(393, 852) && scale == 1) {
              await capture(tester, key, '${language.code}-${theme.name}-top');
            }
            final scroll = tester.state<ScrollableState>(
              find.byType(Scrollable).first,
            );
            scroll.position.jumpTo(scroll.position.maxScrollExtent);
            await tester.pumpAndSettle();
            final nearby = find.byKey(const ValueKey('home-nearby'));
            expect(nearby, findsOneWidget);
            final rect = tester.getRect(nearby);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(size.width));
            expect(rect.bottom, lessThanOrEqualTo(tester.getRect(nav).top));
            expect(tester.takeException(), isNull);
            for (final service in HomeServiceType.values) {
              final card = tester.getRect(
                find.byKey(ValueKey('home-service-${service.name}')),
              );
              final panel = tester.getRect(
                find.byKey(ValueKey('home-service-panel-${service.name}')),
              );
              expect(panel.top, greaterThanOrEqualTo(card.top - 0.01));
              expect(panel.bottom, lessThanOrEqualTo(card.bottom + 0.01));
              expect(panel.left, greaterThanOrEqualTo(card.left));
              expect(panel.right, lessThanOrEqualTo(card.right));
            }
            if (size == const Size(393, 852) && scale == 1) {
              await capture(
                tester,
                key,
                '${language.code}-${theme.name}-bottom',
              );
            }
          });
        }
      }
    }
  }

  testWidgets(
    'Home shows the compact hero, six shortcuts and inset service panels',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await open(tester);
      expect(find.byKey(const ValueKey('home-notifications')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-notifications-unread')),
        findsNothing,
      );
      final hero = tester.getRect(find.byType(HomeHeroSection));
      expect(hero.height, closeTo(348, 8));
      final shortcuts = [
        'visa',
        'calculator',
        'calendar',
        'support',
        'news',
        'chat',
      ];
      final row = shortcuts
          .map(
            (slug) =>
                tester.getRect(find.byKey(ValueKey('home-shortcut-$slug'))),
          )
          .toList();
      for (final tile in row) {
        expect(tile.top, row.first.top);
        expect(tile.width, greaterThanOrEqualTo(48));
      }
      final card = tester.getRect(
        find.byKey(const ValueKey('home-service-citizenship')),
      );
      final panel = tester.getRect(
        find.byKey(const ValueKey('home-service-panel-citizenship')),
      );
      expect(panel.left - card.left, closeTo(10, .1));
      expect(panel.top - card.top, closeTo(79, 1));
      expect(card.bottom - panel.bottom, closeTo(10, .1));
      await tester.tap(find.byKey(const ValueKey('home-shortcut-chat')));
      await tester.pumpAndSettle();
      expect(find.text('Chat is not available yet.'), findsOneWidget);
    },
  );

  testWidgets('tabs select correctly and preserve Home state', (tester) async {
    await open(tester);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    await tester.ensureVisible(search);
    await tester.enterText(search, 'attestation');
    await tester.pump(const Duration(milliseconds: 400));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final offset = scroll.position.pixels;
    for (final tab in ['services', 'applications', 'appointments', 'account']) {
      await tester.tap(find.byKey(ValueKey('home-nav-$tab')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          ValueKey(
            tab == 'account'
                ? 'account-screen'
                : tab == 'services' ||
                      tab == 'appointments' ||
                      tab == 'applications'
                ? '$tab-screen'
                : '$tab-empty-screen',
          ),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home-search')), findsNothing);
      final bar = tester.widget<HomeBottomNavigation>(
        find.byType(HomeBottomNavigation),
      );
      expect(bar.selected.name, tab);
      expect(tester.takeException(), isNull);
    }
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-search')), findsOneWidget);
    expect(tester.widget<EditableText>(search).controller.text, 'attestation');
    expect(scroll.position.pixels, offset);
    await tester.tap(find.byKey(const ValueKey('home-nav-home')));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, 0);
    await tester.tap(find.byKey(const ValueKey('home-view-services')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('services-screen')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sign-in')));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
  });

  testWidgets('search filters bundled services and clear restores them', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    await tester.enterText(search, '  ATTESTATION  ');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('home-service-attestation')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('home-service-citizenship')),
      findsNothing,
    );
    await tester.enterText(search, 'no-matching-service');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No matching services found.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    for (final service in HomeServiceType.values) {
      expect(
        find.byKey(ValueKey('home-service-${service.name}')),
        findsOneWidget,
      );
    }
  });

  testWidgets('community can be dismissed without replacing the page', (
    tester,
  ) async {
    await open(tester);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final dismiss = find.byKey(const ValueKey('home-dismiss-community'));
    await tester.ensureVisible(dismiss);
    await tester.pumpAndSettle();
    await tester.tap(dismiss);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-community-card')), findsNothing);
    expect(getIt<AppRouter>().current.name, HomeRoute.name);
  });

  testWidgets('theme and language use shared persistent settings', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('home-theme')));
    await tester.pumpAndSettle();
    expect(getIt<SettingsBloc>().themeMode, ThemeMode.dark);
    await tester.tap(find.byKey(const ValueKey('home-language')));
    await tester.pumpAndSettle();
    expect(getIt<SettingsBloc>().language, LanguageEnum.arabic);
    expect(find.text('الخدمات'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(HomeScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('system insets stay outside the navigation pill', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await open(tester);
    double? pillHeight;
    for (final inset in [0.0, 24.0, 34.0, 48.0]) {
      tester.view.padding = FakeViewPadding(top: 24, bottom: inset);
      tester.view.viewPadding = FakeViewPadding(top: 24, bottom: inset);
      await tester.pumpAndSettle();
      final pill = tester.getRect(
        find.byKey(const ValueKey('home-navigation-bar')),
      );
      pillHeight ??= pill.height;
      expect(pill.height, closeTo(pillHeight, .1));
      expect(
        pill.bottom,
        closeTo(852 - (inset < 28 ? 28 : inset), .1),
        reason: 'Consume the system inset exactly once, outside the pill',
      );
    }
    tester.view.physicalSize = const Size(568, 320);
    tester.view.padding = const FakeViewPadding(left: 44, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(left: 44, bottom: 24);
    await tester.pumpAndSettle();
    final landscape = tester.getRect(
      find.byKey(const ValueKey('home-navigation-bar')),
    );
    expect(landscape.left, greaterThanOrEqualTo(44));
    expect(landscape.bottom, lessThanOrEqualTo(320 - 24 - 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('system icons follow the visible tab and theme', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await open(tester);
    expect(
      SystemChrome.latestStyle!.statusBarIconBrightness,
      Brightness.light,
      reason: 'Home starts with a photograph behind the status bar',
    );
    expect(
      SystemChrome.latestStyle!.systemNavigationBarIconBrightness,
      Brightness.dark,
    );
    final cover = find.byKey(const ValueKey('home-status-bar-background'));
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(cover, findsNothing);
    position.jumpTo(80);
    await tester.pumpAndSettle();
    expect(cover, findsOneWidget);
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.dark);
    position.jumpTo(tester.getSize(find.byType(HomeHeroSection)).height);
    await tester.pumpAndSettle();
    expect(tester.getRect(cover), const Rect.fromLTWH(0, 0, 393, 24));
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.dark);
    position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(cover, findsNothing);
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.light);
    await tester.tap(find.byKey(const ValueKey('home-nav-applications')));
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.dark);
    expect(
      SystemChrome.latestStyle!.systemNavigationBarIconBrightness,
      Brightness.dark,
    );
    getIt<SettingsBloc>().add(SettingsThemeChanged(ThemeMode.dark));
    await getIt<SettingsBloc>().stream.first;
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.light);
    expect(
      SystemChrome.latestStyle!.systemNavigationBarIconBrightness,
      Brightness.light,
    );
  });

  testWidgets(
    'keyboard hides navigation and search remains scrollable on a notched phone',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 667);
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(() {
        tester.view.resetDevicePixelRatio();
        tester.view.resetPhysicalSize();
        tester.view.resetPadding();
        tester.view.resetViewPadding();
        tester.view.resetViewInsets();
      });
      await open(tester, language: LanguageEnum.arabic);
      await tester.ensureVisible(search);
      await tester.pumpAndSettle();
      await tester.enterText(search, 'العقارات');
      await tester.pump(const Duration(milliseconds: 400));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      tester.view.padding = const FakeViewPadding(top: 59);
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(search), alignment: 0.3);
      await tester.pumpAndSettle();
      expect(find.byType(HomeBottomNavigation), findsNothing);
      expect(tester.getRect(search).bottom, lessThanOrEqualTo(387));
      expect(
        find.byKey(const ValueKey('home-service-realEstate')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Home keeps the hero and shortcuts during loading and retry', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    final repository = _Repository();
    final key = await open(tester, repository: repository);
    await tester.pump(const Duration(milliseconds: 250));
    final loading = find.byKey(const ValueKey('home-quick-loading'));
    expect(loading, findsOneWidget);
    expect(search, findsOneWidget);
    expect(find.byType(HomeHeroSection), findsOneWidget);
    expect(
      find.byKey(const ValueKey('home-service-citizenship')),
      findsNothing,
    );
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.light);
    await Scrollable.ensureVisible(tester.element(loading), alignment: .65);
    await tester.pump(const Duration(milliseconds: 200));
    await capture(tester, key, 'home-quick-loading');
    repository.requests.single.complete(
      const Left(ServerFailure(errorCode: ServerErrorCode.timeout)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(loading, findsNothing);
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(loading, findsOneWidget);
    expect(repository.requests, hasLength(2));
    repository.requests.last.complete(Right(HomeDesignContent().read()));
    await tester.pumpAndSettle();
    expect(find.text('Quick access'), findsOneWidget);
    expect(loading, findsNothing);
    expect(
      find.byKey(const ValueKey('home-service-citizenship')),
      findsOneWidget,
    );
  });

  testWidgets(
    'Arabic search replaces the skeleton when results arrive or the query clears',
    (tester) async {
      await open(tester, language: LanguageEnum.arabic, theme: ThemeMode.dark);
      final loading = find.byKey(const ValueKey('home-search-loading'));
      await tester.ensureVisible(search);
      await tester.enterText(search, 'العقارات');
      await tester.pump();
      expect(loading, findsOneWidget);
      expect(find.bySemanticsLabel('جارٍ تحميل المحتوى'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(loading, findsNothing);
      expect(
        find.byKey(const ValueKey('home-service-realEstate')),
        findsOneWidget,
      );
      await tester.enterText(search, 'new');
      await tester.pump();
      expect(loading, findsOneWidget);
      await tester.enterText(search, '');
      await tester.pumpAndSettle();
      expect(loading, findsNothing);
      expect(
        find.byKey(const ValueKey('home-service-citizenship')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'refresh preserves content, query and position through a network failure',
    (tester) async {
      final repository = _Repository();
      await open(tester, repository: repository);
      repository.requests.single.complete(Right(HomeDesignContent().read()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(search);
      await tester.enterText(search, 'attestation');
      await tester.pump(const Duration(milliseconds: 400));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final offset = scroll.position.pixels;
      final refresh = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pump();
      expect(find.byKey(const ValueKey('home-search')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-service-attestation')),
        findsOneWidget,
      );
      expect(scroll.position.pixels, offset);
      repository.requests.last.complete(
        const Left(ServerFailure(errorCode: ServerErrorCode.timeout)),
      );
      await refresh;
      await tester.pump();
      expect(find.byType(BaseErrorWidget), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        tester.widget<EditableText>(search).controller.text,
        'attestation',
      );
      expect(scroll.position.pixels, offset);
      final retry = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pump();
      repository.requests.last.complete(Right(HomeDesignContent().read()));
      await retry;
      await tester.pump();
      expect(repository.requests, hasLength(3));
      expect(
        tester.widget<EditableText>(search).controller.text,
        'attestation',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('header and community controls have comfortable touch targets', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await open(tester);
    for (final key in [
      'home-theme',
      'home-language',
      'home-safety-box',
      'home-notifications',
      'home-dismiss-community',
    ]) {
      final size = tester.getSize(find.byKey(ValueKey(key)));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('Services is larger and centered in the shared navigation bar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await open(tester);
    final bar = tester.getRect(
      find.byKey(const ValueKey('home-navigation-bar')),
    );
    expect(bar.left, closeTo(16, 0.1));
    expect(bar.right, closeTo(377, 0.1));
    expect(bar.height, closeTo(68, .1));
    double? iconCenter;
    double? labelTop;
    for (final tab in HomeTab.values) {
      final item = find.byKey(ValueKey('home-nav-${tab.name}'));
      final rect = tester.getRect(item);
      expect(rect.left, greaterThanOrEqualTo(bar.left));
      expect(rect.right, lessThanOrEqualTo(bar.right));
      final icon = find.descendant(
        of: item,
        matching: find.byType(BaseSvgIcon),
      );
      expect(
        tester.getSize(icon),
        tab == HomeTab.services ? const Size(32, 32) : const Size(24, 24),
      );
      iconCenter ??= tester.getCenter(icon).dy;
      expect(tester.getCenter(icon).dy, closeTo(iconCenter, 0.1));
      if (tab == HomeTab.services) {
        expect(tester.getCenter(item).dx, closeTo(bar.center.dx, 0.1));
        expect(
          tester.getSize(find.byKey(const ValueKey('home-services-control'))),
          const Size(44, 44),
        );
      }
      final label = find.descendant(of: item, matching: find.byType(Text));
      expect(tester.widget<Text>(label).style!.fontSize, 10);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(
        paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: tester.widget<Text>(label).data!.length,
          ),
        ),
        hasLength(1),
      );
      if (tab != HomeTab.services) {
        labelTop ??= tester.getTopLeft(label).dy;
        expect(tester.getTopLeft(label).dy, closeTo(labelTop, 0.1));
        expect(rect.height, closeTo(54, .1));
        expect(
          tester.getRect(label).top - tester.getRect(icon).bottom,
          closeTo(2, .1),
        );
      }
    }
  });

  testWidgets(
    'Floating navigation shows one pill on press, cancel and selection',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await open(tester);
      final bar = find.byKey(const ValueKey('home-navigation-bar'));
      final bounds = tester.getRect(bar);
      final decoration =
          tester.widget<DecoratedBox>(bar).decoration as BoxDecoration;
      expect(decoration.color, Colors.white);
      expect(decoration.border, Border.all(color: const Color(0x120E0F12)));
      expect(decoration.borderRadius, BorderRadius.circular(999));
      expect(decoration.boxShadow!.single.color, const Color(0x590E0F12));
      expect(decoration.boxShadow!.single.offset, const Offset(0, 12));
      final application = find.byKey(const ValueKey('home-nav-applications'));
      expect(
        find.descendant(of: application, matching: find.text('Application')),
        findsOneWidget,
      );
      void check(HomeTab selected) {
        expect(tester.getRect(bar), bounds);
        for (final tab in HomeTab.values.where(
          (item) => item != HomeTab.services,
        )) {
          final indicator = find.byKey(
            ValueKey('home-nav-indicator-${tab.name}'),
          );
          final fill =
              tester.widget<Container>(indicator).decoration as ShapeDecoration;
          expect(fill.shape, isA<StadiumBorder>());
          expect(
            fill.color,
            tab == selected ? const Color(0xFFF3F4F6) : Colors.transparent,
          );
          final foreground = tab == selected
              ? const Color(0xFF0E0F12)
              : const Color(0xFF868892);
          final label = find.descendant(
            of: indicator,
            matching: find.byType(Text),
          );
          final icon = find.descendant(
            of: indicator,
            matching: find.byType(BaseSvgIcon),
          );
          expect(tester.widget<Text>(label).style!.color, foreground);
          expect(tester.widget<BaseSvgIcon>(icon).color, foreground);
          expect(
            tester.getRect(indicator).contains(tester.getCenter(label)),
            isTrue,
          );
          expect(
            tester.getRect(indicator).contains(tester.getCenter(icon)),
            isTrue,
          );
        }
      }

      check(HomeTab.home);
      final press = await tester.startGesture(tester.getCenter(application));
      await tester.pump(const Duration(milliseconds: 150));
      check(HomeTab.applications);
      await press.cancel();
      await tester.pumpAndSettle();
      check(HomeTab.home);
      await tester.tap(application);
      await tester.pumpAndSettle();
      check(HomeTab.applications);
      await tester.tap(find.byKey(const ValueKey('home-nav-services')));
      await tester.pumpAndSettle();
      check(HomeTab.services);
    },
  );

  testWidgets(
    'Samsung-width navigation keeps whole labels at 110% text without reducing font size',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(384, 853);
      tester.platformDispatcher.textScaleFactorTestValue = 1.1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      expect(
        tester
            .getSize(find.byKey(const ValueKey('home-navigation-bar')))
            .height,
        lessThanOrEqualTo(72),
        reason: 'The phone bar should stay close to the Figma height',
      );
      for (final active in HomeTab.values) {
        await tester.tap(find.byKey(ValueKey('home-nav-${active.name}')));
        await tester.pumpAndSettle();
        for (final tab in HomeTab.values) {
          final item = find.byKey(ValueKey('home-nav-${tab.name}'));
          final label = find.descendant(of: item, matching: find.byType(Text));
          final text = tester.widget<Text>(label);
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(
            text.style!.fontWeight,
            tab == active ? FontWeight.w700 : FontWeight.w500,
            reason: 'Only the selected tab should have a bold label',
          );
          final indicator = find.byKey(
            tab == HomeTab.services
                ? const ValueKey('home-services-control')
                : ValueKey('home-nav-icon-slot-${tab.name}'),
          );
          expect(
            tester.getRect(indicator).bottom,
            lessThan(tester.getRect(label).top),
            reason: 'The icon indicator must not surround the label',
          );
          expect(
            paragraph.getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: text.data!.length),
            ),
            hasLength(1),
            reason: '${tab.name} should not leave an orphan letter',
          );
          expect(
            MediaQuery.textScalerOf(
              tester.element(label),
            ).scale(text.style!.fontSize!),
            greaterThan(text.style!.fontSize!),
          );
        }
      }
      final services = find.byKey(const ValueKey('home-nav-services'));
      expect(tester.getCenter(services).dx, closeTo(192, .1));
    },
  );

  for (final reducedMotion in [false, true]) {
    testWidgets('hero photo respects reduced motion: $reducedMotion', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reducedMotion);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester);
      final photo = find.byKey(const ValueKey('home-hero-photo'));
      final hero = find.byType(HomeHeroSection);
      final before = tester.getRect(photo).top - tester.getRect(hero).top;
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(80);
      await tester.pumpAndSettle();
      final after = tester.getRect(photo).top - tester.getRect(hero).top;
      if (reducedMotion) {
        expect(after, closeTo(before, 0.1));
      } else {
        expect(after, greaterThan(before));
      }
    });
  }

  test('supporting text remains readable on both Home surfaces', () {
    for (final colors in [AppColors.light, AppColors.dark]) {
      for (final surface in [colors.homeCardSurface, colors.homeFieldSurface]) {
        final foreground = colors.homeSupportingText.computeLuminance();
        final background = surface.computeLuminance();
        final lighter = foreground > background ? foreground : background;
        final darker = foreground > background ? background : foreground;
        expect((lighter + 0.05) / (darker + 0.05), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test(
    'Home requests prevent duplicates and ignore a disposed response',
    () async {
      final repository = _Repository();
      final bloc = HomeBloc(homeRepository: repository);
      bloc.add(HomeRequested());
      bloc.add(HomeRequested());
      await pumpEventQueue();
      expect(repository.requests, hasLength(1));
      await bloc.close();
      repository.requests.single.complete(Right(HomeDesignContent().read()));
      await pumpEventQueue();
      expect(bloc.state, isA<HomeLoading>());
    },
  );
}
