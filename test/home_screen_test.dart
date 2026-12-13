import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/request/request_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/presentation/widgets/base_svg_icon.dart';
import 'package:one11_group/core/theme/app_colors.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/home/data/datasources/local/home_design_content.dart';
import 'package:one11_group/features/home/domain/entities/home_overview.dart';
import 'package:one11_group/features/home/domain/repositories/home_repository.dart';
import 'package:one11_group/features/home/presentation/blocs/home_cubit.dart';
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
  Future<Either<Failure, HomeOverview>> getOverview() {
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
            Assets.icons.png.welcome.citizenship,
            Assets.icons.png.welcome.realEstate,
            Assets.icons.png.welcome.visas,
            Assets.icons.png.welcome.advisory,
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
              expect(panel.top, greaterThanOrEqualTo(card.top));
              expect(panel.bottom, lessThanOrEqualTo(card.bottom));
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
    'tabs open empty pages, select correctly, and preserve Home state',
    (tester) async {
      await open(tester);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      await tester.ensureVisible(search);
      await tester.enterText(search, 'attestation');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final offset = scroll.position.pixels;
      for (final tab in [
        'services',
        'applications',
        'appointments',
        'account',
      ]) {
        await tester.tap(find.byKey(ValueKey('home-nav-$tab')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            ValueKey(tab == 'account' ? 'account-screen' : '$tab-empty-screen'),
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
      expect(
        tester.widget<EditableText>(search).controller.text,
        'attestation',
      );
      expect(scroll.position.pixels, offset);
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, 0);
      await tester.tap(find.byKey(const ValueKey('home-view-services')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('services-empty-screen')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-sign-in')));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
    },
  );

  testWidgets('search filters bundled services and clear restores them', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    await tester.enterText(search, '  ATTESTATION  ');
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
    expect(getIt<AppSettings>().themeMode, ThemeMode.dark);
    await tester.tap(find.byKey(const ValueKey('home-language')));
    await tester.pumpAndSettle();
    expect(getIt<AppSettings>().language, LanguageEnum.arabic);
    expect(find.text('الخدمات'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(HomeScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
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

  testWidgets('loading, failure and retry use shared request states', (
    tester,
  ) async {
    final repository = _Repository();
    await open(tester, repository: repository);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repository.requests.single.complete(
      const Left(ServerFailure(errorCode: ServerErrorCode.timeout)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(repository.requests, hasLength(2));
    repository.requests.last.complete(Right(HomeDesignContent().read()));
    await tester.pumpAndSettle();
    expect(find.text('Quick access'), findsOneWidget);
  });

  testWidgets(
    'refresh preserves content, query and position through a network failure',
    (tester) async {
      final repository = _Repository();
      await open(tester, repository: repository);
      repository.requests.single.complete(Right(HomeDesignContent().read()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(search);
      await tester.enterText(search, 'attestation');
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
      'home-dismiss-community',
    ]) {
      final size = tester.getSize(find.byKey(ValueKey(key)));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('all five tabs share one bar and aligned icons', (tester) async {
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
    expect(bar.left, closeTo(20, 0.1));
    expect(bar.right, closeTo(373, 0.1));
    double? iconTop;
    for (final tab in HomeTab.values) {
      final item = find.byKey(ValueKey('home-nav-${tab.name}'));
      final rect = tester.getRect(item);
      expect(rect.left, greaterThanOrEqualTo(bar.left));
      expect(rect.right, lessThanOrEqualTo(bar.right));
      final icon = find.descendant(
        of: item,
        matching: find.byType(BaseSvgIcon),
      );
      expect(tester.getSize(icon), const Size(24, 24));
      iconTop ??= tester.getTopLeft(icon).dy;
      expect(tester.getTopLeft(icon).dy, closeTo(iconTop, 0.1));
      final label = find.descendant(of: item, matching: find.byType(Text));
      expect(tester.widget<Text>(label).style!.fontSize, 11);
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
      expect(
        tester.getTopLeft(label).dy - tester.getBottomLeft(icon).dy,
        closeTo(4, 0.1),
      );
    }
  });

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
      final cubit = HomeCubit(repository);
      final loading = cubit.load();
      await cubit.load();
      expect(repository.requests, hasLength(1));
      await cubit.close();
      repository.requests.single.complete(Right(HomeDesignContent().read()));
      await loading;
      expect(cubit.state.status, RequestStatus.loading);
    },
  );
}
