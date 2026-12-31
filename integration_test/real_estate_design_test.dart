import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/catalogue_design_fixtures.dart';
import 'fixtures/home_reference_fixture.dart';
import 'fixtures/support_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Real Estate countries, filters, property details and enquiry', (
    tester,
  ) async {
    HydratedBloc.storage = MemoryBlocStorage();
    addTearDown(() async {
      await HydratedBloc.storage.close();
      HydratedBloc.storage = null;
    });
    await configureInjection('dev');
    addTearDown(resetInjection);
    final session = await HomeReferenceFixture.install();
    addTearDown(session.close);
    await installCatalogueDesignFixtures();
    final support = await SupportFixture.install();
    runApp(const App());
    await tester.pumpAndSettle();
    final settings = getIt<SettingsBloc>(),
        language = settings.language,
        theme = settings.themeMode;
    addTearDown(() async {
      settings.add(SettingsLanguageChanged(language));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(theme));
      await settings.stream.first;
    });
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    Future<void> capture(String name) async {
      await binding.reassembleApplication();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      if (target.hitTestable().evaluate().isEmpty) {
        await Scrollable.ensureVisible(tester.element(target), alignment: .3);
      }
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final rtl in [false, true]) {
      settings.add(
        SettingsLanguageChanged(
          rtl ? LanguageEnum.arabic : LanguageEnum.english,
        ),
      );
      await settings.stream.first;
      settings.add(
        SettingsThemeChanged(rtl ? ThemeMode.dark : ThemeMode.light),
      );
      await settings.stream.first;
      unawaited(
        getIt<AppRouter>().replaceAll([
          const HomeRoute(),
          const RealEstateRoute(),
        ], updateExistingRoutes: false),
      );
      await tester.pumpAndSettle();
      final suffix =
          '${Platform.isIOS ? 'ios' : 'android'}-${rtl ? 'ar-dark' : 'en'}';
      await capture('real-estate-countries-$suffix');
      expect(
        find.byKey(const ValueKey('property-back')).hitTestable(),
        findsOneWidget,
      );
      await tap('property-country-uae');
      await capture('real-estate-empty-$suffix');
      expect(
        find.byKey(const ValueKey('property-filters-button')),
        findsNothing,
      );
      await tap('property-empty-action');
      await tester.enterText(
        find.byKey(const ValueKey('property-country-field')),
        rtl ? 'اليونان' : 'Greece',
      );
      await tester.pumpAndSettle();
      await tap('property-country-greece');
      await capture('real-estate-listing-$suffix');
      final listingPosition = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('property-listing-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      listingPosition.jumpTo(listingPosition.maxScrollExtent);
      await tester.pumpAndSettle();
      await capture('real-estate-listing-bottom-$suffix');
      // The feed releases offscreen controls while browsing the last card.
      listingPosition.jumpTo(listingPosition.minScrollExtent);
      await tester.pumpAndSettle();
      await tap('property-filter-rent');
      expect(
        find.byKey(const ValueKey('property-open-curve-park-6')),
        findsNothing,
      );
      await capture('real-estate-rent-$suffix');
      await tap('property-filter-all');
      await tap('property-open-curve-park-6');
      await capture('real-estate-details-$suffix');
      await tap('property-photos');
      await capture('real-estate-gallery-$suffix');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('property-detail-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await capture('real-estate-details-bottom-$suffix');
      expect(
        find.byKey(const ValueKey('property-contact')).hitTestable(),
        findsOneWidget,
      );
      await tap('property-contact');
      expect(find.byType(SupportScreen), findsOneWidget);
      expect(
        tester.widget<SupportScreen>(find.byType(SupportScreen)).initialMessage,
        contains('G06'),
      );
      expect(support.submissions, 0);
    }
    expect(tester.takeException(), isNull);
  });
}
