import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/auth_harness.dart';
import 'fixtures/account_fixture.dart';
import 'fixtures/appointments_fixture.dart';
import 'fixtures/community_fixture.dart';
import 'fixtures/support_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Dev walkthrough with isolated data and local navigation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    HydratedBloc.storage = MemoryBlocStorage();
    final blockedRequests = <String>[];
    addTearDown(() async {
      await resetInjection();
      await HydratedBloc.storage.close();
      HydratedBloc.storage = null;
    });
    await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      afterInjection: () async {
        getIt<Dio>().interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              blockedRequests.add('${options.method} ${options.path}');
              handler.reject(DioException(requestOptions: options));
            },
          ),
        );
        await AccountDesignFixture.install();
        await installDesignAppointments();
        await CommunityFixture.install();
        await SupportFixture.install();
      },
    );
    final router = getIt<AppRouter>();
    final settings = getIt<SettingsBloc>();
    final auth = getIt<AuthBloc>();
    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> settle() async {
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 8),
      );
      expect(tester.takeException(), isNull);
    }

    Future<void> capture(String name) async {
      await settle();
      await tester.pump(const Duration(milliseconds: 250));
      debugPrint('REVIEW $name ${router.current.name}');
      await binding.takeScreenshot(name);
    }

    Future<void> tap(String name) async {
      final target = key(name);
      expect(target, findsOneWidget, reason: name);
      await tester.tap(target);
      await settle();
    }

    Future<void> page(PageRouteInfo route, String name) async {
      unawaited(router.push(route));
      await capture(name);
      expect(router.current.name, route.routeName);
      await router.maybePop();
      await settle();
    }

    Future<void> tabs(String prefix) async {
      for (final tab in [
        'services',
        'applications',
        'appointments',
        'account',
        'home',
      ]) {
        await tap('home-nav-$tab');
        await capture('$prefix-$tab');
        if (tab == 'account') {
          expect(find.text('Angel Test'), findsOneWidget);
          expect(find.textContaining('angel@example.com'), findsNothing);
          expect(find.textContaining('501234567'), findsNothing);
        }
        expect(key('home-navigation-bar'), findsOneWidget);
        final bar = tester.getRect(key('home-navigation-bar'));
        final media = MediaQuery.of(tester.element(key('home-navigation-bar')));
        expect(
          bar.bottom,
          lessThanOrEqualTo(media.size.height - media.viewPadding.bottom + 1),
        );
      }
    }

    await capture('guest-home');
    await page(SignInRoute(), 'sign-in');
    await page(CreateAccountRoute(), 'register');
    await page(VisaRoute(), 'visa');
    await auth.signIn(const SessionTokens(accessToken: 'simulator-fixture'));
    await settle();
    await tabs('en');
    final search = find.descendant(
      of: key('home-search'),
      matching: find.byType(EditableText),
    );
    Future<void> typeQuery(String query) async {
      await Scrollable.ensureVisible(tester.element(search), alignment: 0.2);
      await settle();
      await tester.tap(search);
      await settle();
      await tester.enterText(search, query);
      await settle();
      expect(tester.widget<EditableText>(search).controller.text, query);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle();
    }

    await typeQuery('attestation');
    await capture('en-search');
    expect(key('home-status-bar-background'), findsOneWidget);
    await tester.ensureVisible(key('home-service-attestation'));
    await capture('en-search-scrolled');
    expect(key('home-status-bar-background'), findsOneWidget);
    expect(key('home-service-citizenship'), findsNothing);
    await typeQuery('no-matching-service');
    await capture('en-search-empty');
    expect(find.text('No matching services found.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await settle();
    expect(key('home-service-citizenship'), findsOneWidget);
    await tap('home-nav-appointments');
    final appointments = getIt<AppointmentsRepository>() as AppointmentsFixture;
    appointments.listFailure = const ServerFailure(
      errorCode: ServerErrorCode.timeout,
    );
    await tap('appointments-list-tab');
    await capture('en-appointments-error');
    appointments.listFailure = null;
    await tester.tap(find.text('Try again'));
    await capture('en-appointments-list');
    expect(find.text('Private wealth review'), findsOneWidget);
    await tap('home-nav-applications');
    await tap('application-CBI-2041');
    await capture('en-application-detail');
    await router.topMostRouter().maybePop();
    await settle();
    await tap('home-nav-home');
    // The first tap restores the retained offset. A second tap returns to top.
    expect(key('home-status-bar-background'), findsOneWidget);
    await tap('home-nav-home');
    expect(key('home-status-bar-background'), findsNothing);
    await page(SupportRoute(), 'en-support');
    await page(const NewsRoute(), 'en-news');
    await page(CalculatorRoute(), 'en-calculator');
    await page(const CitizenshipRoute(), 'en-citizenship');
    await page(const RealEstateRoute(), 'en-real-estate');
    await page(PropertyListingRoute(countryId: 'greece'), 'en-listing');
    await page(PropertyDetailRoute(propertyId: 'curve-park-6'), 'en-property');
    await page(const PersonalDetailsRoute(), 'en-personal-details');
    await page(const CommunityBrowserRoute(), 'en-community');
    settings.add(const SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(const SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await settle();
    await tabs('ar-dark');
    await page(SupportRoute(), 'ar-dark-support');
    await page(const NewsRoute(), 'ar-dark-news');
    await auth.signOut();
    await settle();
    await tap('home-nav-applications');
    await capture('guest-applications');
    expect(key('application-CBI-2041'), findsNothing);
    expect(blockedRequests, isEmpty);
  });
}
