import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/services/domain/entities/service_catalogue.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/features/services/presentation/screens/services_screen.dart';
import 'package:one11_group/features/services/presentation/blocs/services/services_bloc.dart';
import 'package:one11_group/features/services/presentation/widgets/service_catalogue_grid.dart';
import 'package:one11_group/features/services/presentation/widgets/services_filters.dart';
import 'package:one11_group/features/home/presentation/home_destination.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/services_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    HydratedBloc.storage = MemoryBlocStorage();
    addTearDown(() async {
      await HydratedBloc.storage.close();
      HydratedBloc.storage = null;
    });
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<ServicesFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    ServicesFixture? fixture,
  }) async {
    final repo = fixture ?? ServicesFixture();
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [ServicesRoute()]),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<ServicesRepository>();
        getIt.registerSingleton<ServicesRepository>(repo);
      },
    );
    if (repo.failure == null) {
      await tester.runAsync(
        () => Future.wait([
          for (final item in repo.catalogue.services)
            precacheImage(
              AssetImage(item.image!.path),
              tester.element(find.byType(ServicesScreen)),
            ),
        ]),
      );
      await tester.pumpAndSettle();
    }
    return repo;
  }

  final search = find.descendant(
    of: find.byKey(const ValueKey('services-search')),
    matching: find.byType(EditableText),
  );
  Finder service(String id) => find.byKey(ValueKey('catalogue-service-$id'));
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final scrollable = find
        .descendant(
          of: find.byKey(const ValueKey('services-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;
    for (var i = 0; finder.evaluate().isEmpty && i < 80; i++) {
      position.jumpTo(
        (position.pixels + 300).clamp(0, position.maxScrollExtent),
      );
      await tester.pump();
    }
    await Scrollable.ensureVisible(tester.element(finder));
    await tester.pumpAndSettle();
  }

  Future<void> category(WidgetTester tester, String id) async {
    final chip = find.byKey(ValueKey('services-filter-$id'));
    await Scrollable.ensureVisible(tester.element(chip));
    await tester.pumpAndSettle();
    await tester.tap(chip);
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
          testWidgets('Services fit $size $language $theme scale=$scale', (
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
            expect(
              find.byKey(const ValueKey('services-screen')),
              findsOneWidget,
            );
            expect(
              tester
                  .widget<HomeBottomNavigation>(
                    find.byType(HomeBottomNavigation),
                  )
                  .selected,
              HomeTab.services,
            );
            expect(tester.takeException(), isNull);
            final last = service('technology-media');
            await reveal(tester, last);
            expect(last.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
            final bar = tester.getRect(
              find.byKey(const ValueKey('home-navigation-bar')),
            );
            expect(tester.getRect(last).bottom, lessThanOrEqualTo(bar.top));
            for (final tile in find.byType(ServiceCatalogueTile).evaluate()) {
              final card = find.byWidget(tile.widget);
              final bounds = tester.getRect(card).inflate(.5);
              final artworkBounds = tester.getRect(
                find.descendant(of: card, matching: find.byType(Image)),
              );
              for (final label
                  in find
                      .descendant(of: card, matching: find.byType(Text))
                      .evaluate()) {
                expect(
                  artworkBounds.overlaps(
                    tester.getRect(find.byWidget(label.widget)),
                  ),
                  isFalse,
                  reason:
                      'Service artwork and titles must remain separate in every layout',
                );
              }
              for (final child
                  in find
                      .descendant(
                        of: card,
                        matching: find.byWidgetPredicate(
                          (widget) => widget is Text || widget is Image,
                        ),
                      )
                      .evaluate()) {
                final rect = tester.getRect(find.byWidget(child.widget));
                expect(bounds.contains(rect.topLeft), isTrue);
                expect(bounds.contains(rect.bottomRight), isTrue);
              }
            }
          });
        }
      }
    }
  }
  testWidgets('Services renders the Figma Poppins typography at design size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await open(tester);
    void typography(String label, double size, FontWeight weight) {
      final text = tester.widget<Text>(find.text(label).first);
      expect(text.style!.fontFamily, 'Poppins');
      expect(text.style!.fontSize, closeTo(size, .01));
      expect(text.style!.fontWeight, weight);
    }

    typography('Services', 30, FontWeight.w700);
    typography('All', 13.5, FontWeight.w600);
    typography('Citizenship & immigration', 17, FontWeight.w700);
    typography('Citizenship by Investment', 14, FontWeight.w600);
    typography('Passport Renewal', 10, FontWeight.w600);
    final field = tester.widget<EditableText>(search);
    expect(field.style.fontFamily, 'Poppins');
    expect(field.style.fontSize, closeTo(16, .01));
    expect(field.style.fontWeight, FontWeight.w300);
  });
  testWidgets('Small-screen search works with the keyboard and clear button', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    await open(tester);
    await tester.tap(search);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(find.byType(HomeBottomNavigation), findsNothing);
    await tester.enterText(search, 'passport');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final clear = find.descendant(
      of: find.byKey(const ValueKey('services-search')),
      matching: find.byType(IconButton),
    );
    expect(clear.hitTestable(), findsOneWidget);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(search).controller.text, '');
    FocusManager.instance.primaryFocus?.unfocus();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.byType(HomeBottomNavigation), findsOneWidget);
    await reveal(tester, service('technology-media'));
    expect(service('technology-media').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Dark Services artwork retains its source slot on a light surface',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final fixture = await open(tester, theme: ThemeMode.dark);
      for (final item in fixture.catalogue.services.take(3)) {
        await reveal(tester, service(item.id));
        final surface = find.byKey(ValueKey('catalogue-artwork-${item.id}'));
        final decoration =
            tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
        expect(decoration.color, const Color(0xFFF3F4F6));
        final artwork = find.descendant(
          of: surface,
          matching: find.byType(Image),
        );
        final image = tester.widget<Image>(artwork);
        expect((image.image as AssetImage).assetName, item.image!.path);
        expect(image.filterQuality, FilterQuality.high);
        expect(
          tester.getSize(artwork),
          item.featured ? const Size(78, 72) : const Size(58, 54),
        );
        expect(
          tester.getRect(artwork).bottom,
          lessThan(tester.getRect(find.text(item.name)).top),
          reason: 'The opaque image surface must stay clear of its title',
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('All 25 cards are reachable without building offscreen rows', (
    tester,
  ) async {
    final fixture = await open(tester);
    final cards = find.byType(ServiceCatalogueTile);
    final ids = <String>{};
    expect(fixture.catalogue.services, hasLength(25));
    expect(cards.evaluate().length, lessThan(25));
    expect(service('technology-media'), findsNothing);
    for (var i = 0; i < 40; i++) {
      ids.addAll(
        tester.widgetList<ServiceCatalogueTile>(cards).map((t) => t.service.id),
      );
      if (service('technology-media').evaluate().isNotEmpty) break;
      await tester.drag(
        find.byKey(const ValueKey('services-scroll')),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
    }
    expect(ids, unorderedEquals(fixture.catalogue.services.map((s) => s.id)));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Resizing and rotating preserve search and category state', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await open(tester);
    await category(tester, 'documents');
    await tester.enterText(search, 'translation');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    for (final size in [
      const Size(852, 393),
      const Size(768, 1024),
      const Size(320, 568),
      const Size(393, 852),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await reveal(tester, service('translation'));
      expect(service('translation').hitTestable(), findsOneWidget);
      expect(service('attestation'), findsNothing);
      final filters = tester.widget<ServicesFilters>(
        find.byType(ServicesFilters),
      );
      expect(filters.selected, ServiceCategory.documents);
    }
  });
  testWidgets(
    'Category and bilingual search combine, clear restores the catalogue',
    (tester) async {
      await open(tester);
      await category(tester, 'documents');
      expect(service('attestation'), findsOneWidget);
      expect(service('citizenship'), findsNothing);
      await reveal(tester, search);
      await tester.enterText(search, '  TRANSLATION  ');
      await tester.pumpAndSettle();
      expect(find.byType(ServiceCatalogueTile), findsOneWidget);
      expect(service('translation'), findsOneWidget);
      await tester.enterText(search, 'الترجمة');
      await tester.pumpAndSettle();
      expect(service('translation'), findsOneWidget);
      await tester.enterText(search, 'no-matching-service');
      await tester.pumpAndSettle();
      expect(find.text('No matching services found.'), findsOneWidget);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final reset = find.text('Clear filters');
      await reveal(tester, reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(search).controller.text, '');
      expect(
        tester.widget<ServicesFilters>(find.byType(ServicesFilters)).selected,
        isNull,
      );
      await reveal(tester, service('technology-media'));
      expect(service('technology-media').hitTestable(), findsOneWidget);
      expect(
        tester
            .element(service('technology-media'))
            .read<ServicesBloc>()
            .state
            .data!
            .services,
        hasLength(25),
      );
    },
  );
  testWidgets(
    'Visa Information opens the checker and preserves search on Back',
    (tester) async {
      await open(tester);
      await tester.enterText(search, 'visa');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await reveal(tester, service('visa-information'));
      await tester.tap(service('visa-information'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('visa-passport')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visa-back')));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(search).controller.text, 'visa');
      expect(service('visa-information'), findsOneWidget);
    },
  );
  testWidgets('Switching tabs preserves Services filters and scroll', (
    tester,
  ) async {
    await open(tester);
    await category(tester, 'legal');
    await reveal(tester, service('technology-media'));
    final scroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('services-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final offset = scroll.position.pixels;
    await tester.tap(find.byKey(const ValueKey('home-nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-nav-services')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ServicesFilters>(find.byType(ServicesFilters)).selected,
      ServiceCategory.legal,
    );
    expect(scroll.position.pixels, offset);
    expect(tester.takeException(), isNull);
  });
  testWidgets('No All chip without service categories', (tester) async {
    final repo = ServicesFixture()
      ..catalogue = ServiceCatalogue(services: [], categories: []);
    await open(tester, fixture: repo);
    expect(find.byType(ServicesFilters), findsNothing);
    expect(find.text('All'), findsNothing);
  });
  testWidgets('Failed load retries and refresh retains the selected filters', (
    tester,
  ) async {
    final repo = ServicesFixture()
      ..failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(find.byType(ServicesFilters), findsNothing);
    repo.failure = null;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
    await tester.pumpAndSettle();
    await category(tester, 'wealth');
    final bloc = tester
        .element(find.byType(ServicesFilters))
        .read<ServicesBloc>();
    repo.failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    bloc.add(ServicesRequested());
    await tester.pumpAndSettle();
    expect(
      tester.widget<ServicesFilters>(find.byType(ServicesFilters)).selected,
      ServiceCategory.wealth,
    );
    expect(service('real-estate'), findsOneWidget);
  });
  testWidgets('An API service with a long title grows without artwork overlap', (
    tester,
  ) async {
    final repo = ServicesFixture();
    final image = repo.catalogue.services.first.image;
    final item = CatalogueService(
      id: 'long',
      name:
          'A very long service title supplied by the future catalogue API that must remain completely readable',
      arabicName: 'خدمة',
      category: ServiceCategory.legal,
      image: image,
    );
    repo.catalogue = ServiceCatalogue(services: [item]);
    await open(tester, fixture: repo);
    await reveal(tester, service('long'));
    final text = tester.getRect(find.text(item.name));
    final icon = tester.getRect(
      find.descendant(of: service('long'), matching: find.byType(Image)),
    );
    expect(text.top, greaterThanOrEqualTo(icon.bottom));
    expect(tester.takeException(), isNull);
  });
}
