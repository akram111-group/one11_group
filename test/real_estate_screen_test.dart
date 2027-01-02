import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'dart:async';
import 'package:dartz/dartz.dart' show Either, Left;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/real_estate/data/datasources/local/real_estate_design_content.dart';
import 'package:one11_group/features/real_estate/data/repositories/design_real_estate_repository.dart';
import 'package:one11_group/features/real_estate/domain/entities/property.dart';
import 'package:one11_group/features/real_estate/domain/repositories/real_estate_repository.dart';
import 'package:one11_group/features/real_estate/presentation/widgets/property_card.dart';
import 'package:one11_group/injection.dart';
import 'helpers/auth_harness.dart';

class _GalleryContent extends RealEstateDesignContent {
  @override
  List<Property> get properties {
    final originals = super.properties;
    final first = originals.first;
    return [
      Property(
        id: first.id,
        countryId: first.countryId,
        title: first.title,
        location: first.location,
        price: first.price,
        currency: first.currency,
        status: first.status,
        type: first.type,
        bedrooms: first.bedrooms,
        bathrooms: first.bathrooms,
        area: first.area,
        images: originals.map((p) => p.images.first).toList(),
        sourcePhotoCount: originals.length,
        residencyEligible: first.residencyEligible,
      ),
    ];
  }
}

class EstateSpy extends DesignRealEstateRepository {
  EstateSpy([RealEstateDesignContent? content])
    : super(content ?? RealEstateDesignContent());
  Failure? failure;
  Completer<Either<Failure, List<PropertyCountry>>>? response;
  @override
  Future<Either<Failure, List<PropertyCountry>>> getCountries() async {
    if (response != null) return response!.future;
    if (failure != null) return Left(failure!);
    return super.getCountries();
  }
}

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
  Future<EstateSpy> open(
    WidgetTester tester, {
    String section = 'countries',
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    EstateSpy? repository,
    String? id,
  }) async {
    final repo = repository ?? EstateSpy();
    await pumpAuthApp(
      tester,
      route: section == 'countries'
          ? const RealEstateRoute()
          : section == 'listing'
          ? PropertyListingRoute(countryId: id ?? 'greece')
          : PropertyDetailRoute(propertyId: id ?? 'curve-park-6'),
      language: language,
      theme: theme,
      settleRoute: repo.response == null,
      afterInjection: () async {
        await getIt.unregister<RealEstateRepository>();
        getIt.registerSingleton<RealEstateRepository>(repo);
      },
    );
    return repo;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await Scrollable.ensureVisible(tester.element(target), alignment: .3);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  ScrollPosition position(WidgetTester tester, String section) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(
                ValueKey(switch (section) {
                  'countries' => 'property-countries-scroll',
                  'listing' => 'property-listing-scroll',
                  _ => 'property-detail-scroll',
                }),
              ),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;
  // Lazy rows exist only around the viewport. Verify all unique listings
  // while scrolling, then return to the header for the next interaction.
  Future<Set<String>> listings(WidgetTester tester) async {
    final ids = <String>{};
    final scroll = position(tester, 'listing');
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    for (var step = 0; step < 30; step++) {
      ids.addAll(
        tester
            .widgetList<PropertyCard>(find.byType(PropertyCard))
            .map((card) => card.property.id),
      );
      if (scroll.extentAfter <= 0) break;
      scroll.jumpTo((scroll.pixels + 250).clamp(0, scroll.maxScrollExtent));
      await tester.pumpAndSettle();
    }
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    return ids;
  }

  testWidgets(
    'inline country entry and navigation lead to the correct property',
    (tester) async {
      await open(tester);
      final spain = find.byKey(const ValueKey('property-country-spain'));
      expect(spain, findsNothing);
      final countries = position(tester, 'countries');
      for (var step = 0; step < 20 && spain.evaluate().isEmpty; step++) {
        if (countries.extentAfter <= 0) break;
        countries.jumpTo(
          (countries.pixels + 200).clamp(0, countries.maxScrollExtent),
        );
        await tester.pumpAndSettle();
      }
      expect(spain, findsOneWidget);
      countries.jumpTo(0);
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('property-country-field'));
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Enter country'), findsOneWidget);
      await tester.enterText(field, 'Athens');
      await tester.pumpAndSettle();
      expect(find.textContaining('No matching country'), findsOneWidget);
      await tester.enterText(field, ' GreEcE ');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('property-country-greece')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('property-country-uae')), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(
        find.byType(PropertyCard, skipOffstage: false).evaluate().length,
        lessThan(4),
      );
      expect(await listings(tester), {
        'curve-park-6',
        'sea-view-villa',
        'acropolis-apartment',
        'family-house',
      });
      await tap(tester, 'property-open-curve-park-6');
      expect(find.text('G06'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('property-contact')).hitTestable(),
        findsOneWidget,
      );
      await tap(tester, 'property-back');
      expect(await listings(tester), {
        'curve-park-6',
        'sea-view-villa',
        'acropolis-apartment',
        'family-house',
      });
    },
  );
  testWidgets(
    'quick and sheet filters update results and dismissing preserves selection',
    (tester) async {
      await open(tester, section: 'listing');
      await tap(tester, 'property-filter-rent');
      expect(find.byType(PropertyCard), findsOneWidget);
      expect(find.text('Family house with garden'), findsOneWidget);
      await tap(tester, 'property-filters-button');
      await tap(tester, 'property-sheet-filter-apartment');
      expect(await listings(tester), {'curve-park-6', 'acropolis-apartment'});
      await tap(tester, 'property-filters-button');
      getIt<AppRouter>().navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(await listings(tester), {'curve-park-6', 'acropolis-apartment'});
    },
  );
  testWidgets('listing and detail have no favorite action and retain sharing', (
    tester,
  ) async {
    await open(tester, section: 'listing');
    expect(
      find.byKey(const ValueKey('property-save-curve-park-6')),
      findsNothing,
    );
    await tap(tester, 'property-open-curve-park-6');
    expect(find.byKey(const ValueKey('property-detail-save')), findsNothing);
    expect(find.byKey(const ValueKey('property-share')), findsOneWidget);
    await tap(tester, 'property-back');
    expect(find.byType(PropertyCard), findsWidgets);
  });
  testWidgets(
    'other countries and properties do not borrow Greek inventory or descriptions',
    (tester) async {
      await open(tester, section: 'listing', id: 'uae');
      expect(find.byType(PropertyCard), findsNothing);
      expect(find.text('No properties available'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(resetInjection);
      await open(tester, section: 'detail', id: 'sea-view-villa');
      expect(find.text('G06'), findsNothing);
      expect(find.text('About this property'), findsNothing);
    },
  );
  testWidgets('multiple listing images swipe without navigating until tapped', (
    tester,
  ) async {
    await open(
      tester,
      section: 'listing',
      repository: EstateSpy(_GalleryContent()),
    );
    final cover = find.byKey(const ValueKey('property-open-curve-park-6'));
    await tester.fling(cover, const Offset(-300, 0), 500);
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: cover, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position.pixels, closeTo(position.viewportDimension, .01));
    await tester.tap(cover);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('property-hero-photos')), findsOneWidget);
  });

  testWidgets('Arabic photo order follows the interface direction', (
    tester,
  ) async {
    await open(
      tester,
      section: 'detail',
      repository: EstateSpy(_GalleryContent()),
      language: LanguageEnum.arabic,
    );
    final hero = find.byKey(const ValueKey('property-hero-photos'));
    final pager = find.descendant(of: hero, matching: find.byType(PageView));
    await tester.fling(hero, const Offset(300, 0), 500);
    await tester.pumpAndSettle();
    expect(tester.widget<PageView>(pager).controller!.page, 1);
    await tap(tester, 'property-photos');
    final gallery = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(PageView),
    );
    expect(tester.widget<PageView>(gallery).controller!.page, 1);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery opens on the photo selected in the hero', (
    tester,
  ) async {
    await open(
      tester,
      section: 'detail',
      repository: EstateSpy(_GalleryContent()),
    );
    await tester.fling(
      find.byKey(const ValueKey('property-hero-photos')),
      const Offset(-300, 0),
      500,
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 4'), findsOneWidget);
    await tap(tester, 'property-photos');
    final page = tester.widget<PageView>(
      find.descendant(of: find.byType(Dialog), matching: find.byType(PageView)),
    );
    expect(page.controller!.page, 1);
    final gallery = find.byType(Dialog);
    final fullPhoto = find.descendant(
      of: gallery,
      matching: find.byType(Image),
    );
    expect(tester.widget<Image>(fullPhoto.first).fit, BoxFit.contain);
    await tester.fling(
      find.descendant(of: gallery, matching: find.byType(PageView)),
      const Offset(-300, 0),
      500,
    );
    await tester.pumpAndSettle();
    expect(page.controller!.page, 2);
    expect(find.text('3 / 4'), findsOneWidget);
    await tester.tap(find.byType(CloseButton).first);
    await tester.pumpAndSettle();
    expect(find.text('3 / 4'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('property-hero-photos')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'gallery uses supplied photos and explains unavailable additional photos',
    (tester) async {
      await open(tester, section: 'detail');
      await tap(tester, 'property-photos');
      expect(find.text('Property photos'), findsOneWidget);
      expect(
        find.text(
          'Only the cover photo is available at the moment. More photos will appear when provided.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('property-contact')).hitTestable(),
        findsOneWidget,
      );
    },
  );
  testWidgets('failure retries and unknown property remains an error', (
    tester,
  ) async {
    final repo = EstateSpy()
      ..failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, repository: repo);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    repo.failure = null;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('property-country-greece')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(resetInjection);
    await open(tester, section: 'detail', id: 'unknown');
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(find.byKey(const ValueKey('property-contact')), findsNothing);
  });
  testWidgets('late catalogue response after leaving is ignored', (
    tester,
  ) async {
    final repo = EstateSpy()
      ..response = Completer<Either<Failure, List<PropertyCountry>>>();
    await open(tester, repository: repo);
    await tester.pumpWidget(const SizedBox.shrink());
    repo.response!.complete(
      await DesignRealEstateRepository(
        RealEstateDesignContent(),
      ).getCountries(),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Home and Services open Real Estate and Back returns', (
    tester,
  ) async {
    await pumpAuthApp(tester, route: const HomeRoute());
    final card = find.byKey(const ValueKey('home-service-realEstate'));
    await tester.scrollUntilVisible(
      card,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('real-estate-screen')), findsOneWidget);
    await tap(tester, 'property-back');
    expect(find.byKey(const ValueKey('home-navigation-bar')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(resetInjection);
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [ServicesRoute()]),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('catalogue-service-real-estate')),
      220,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('services-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tap(tester, 'catalogue-service-real-estate');
    expect(find.byKey(const ValueKey('real-estate-screen')), findsOneWidget);
    await tap(tester, 'property-back');
    expect(find.byKey(const ValueKey('services-screen')), findsOneWidget);
  });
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
          for (final section in [
            'countries',
            'listing',
            'empty',
            'detail',
            'gallery',
            'filters',
          ]) {
            testWidgets(
              'Real estate responsive $size $language $theme $scale $section',
              (tester) async {
                tester.view.devicePixelRatio = 1;
                tester.view.physicalSize = size;
                tester.platformDispatcher.textScaleFactorTestValue = scale;
                addTearDown(tester.view.resetDevicePixelRatio);
                addTearDown(tester.view.resetPhysicalSize);
                addTearDown(
                  tester.platformDispatcher.clearTextScaleFactorTestValue,
                );
                await open(
                  tester,
                  section: section == 'gallery'
                      ? 'detail'
                      : section == 'filters' || section == 'empty'
                      ? 'listing'
                      : section,
                  id: section == 'empty' ? 'uae' : null,
                  language: language,
                  theme: theme,
                );
                if (section == 'gallery' || section == 'filters') {
                  await tap(
                    tester,
                    section == 'gallery'
                        ? 'property-photos'
                        : 'property-filters-button',
                  );
                  expect(tester.takeException(), isNull);
                  return;
                }
                final scroll = position(
                  tester,
                  section == 'empty' ? 'listing' : section,
                );
                scroll.jumpTo(scroll.maxScrollExtent);
                await tester.pumpAndSettle();
                if (section == 'empty') {
                  expect(
                    find
                        .byKey(const ValueKey('property-empty-advisor'))
                        .hitTestable(),
                    findsOneWidget,
                  );
                }
                if (section == 'detail') {
                  expect(
                    find
                        .byKey(const ValueKey('property-contact'))
                        .hitTestable(),
                    findsOneWidget,
                  );
                  final last = find.textContaining(
                    language == LanguageEnum.english
                        ? 'Prices are indicative'
                        : 'الأسعار استرشادية',
                  );
                  expect(
                    tester.getBottomLeft(last).dy,
                    lessThanOrEqualTo(
                      tester
                          .getTopLeft(
                            find.byKey(const ValueKey('property-contact')),
                          )
                          .dy,
                    ),
                  );
                }
                expect(tester.takeException(), isNull);
              },
            );
          }
        }
      }
    }
  }
}
