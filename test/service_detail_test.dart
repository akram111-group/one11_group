import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import 'package:one11_group/features/services/data/repositories/service_detail_repository_impl.dart';
import 'package:one11_group/features/services/data/repositories/services_repository_impl.dart';
import 'package:one11_group/features/services/domain/entities/service_detail.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeBackendFixture fixture;
  late ServicesRemoteDataSource remote;
  var failDetail = false;
  setUp(() {
    HydratedBloc.storage = MemoryBlocStorage();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    fixture = HomeBackendFixture();
    failDetail = false;
    remote = ServicesRemoteDataSource(fixture.dio, fixture.configuration);
    fixture.adapter.handler = (r) async {
      if (r.path == 'services/category') {
        return HomeFixtureAdapter.json({'categories': []});
      }
      if (r.path == 'services') {
        return HomeFixtureAdapter.json({'services': HomeFixtureAdapter.cards});
      }
      if (failDetail) return HomeFixtureAdapter.json({}, status: 503);
      final item = HomeFixtureAdapter.cards.singleWhere(
        (row) => r.path == 'services/${row['slug']}',
      );
      return HomeFixtureAdapter.json({
        'id': item['id'],
        'name': item['en_name'],
        'intro': '<p>Introduction &amp; details</p><script>bad()</script>',
        'description': 'Service information',
        'stepsProcedure': '<b>First step</b>',
      });
    };
  });
  tearDown(() async {
    await resetInjection();
    fixture.close();
    await HydratedBloc.storage.close();
    HydratedBloc.storage = null;
  });
  Future<void> install() async {
    await fixture.install();
    await getIt.unregister<ServicesRemoteDataSource>();
    getIt.registerSingleton<ServicesRemoteDataSource>(remote);
    await getIt.unregister<ServicesRepository>();
    getIt.registerSingleton<ServicesRepository>(
      ServicesRepositoryImpl(remote, fixture.configuration, fixture.auth),
    );
  }

  for (final service in PublicService.values) {
    for (final fromHome in [true, false]) {
      testWidgets(
        '${service.slug} from ${fromHome ? 'Quick Access' : 'catalogue'} opens public details',
        (tester) async {
          final visa = service == PublicService.visaApplication;
          await pumpAuthApp(
            tester,
            route: fromHome
                ? const HomeRoute()
                : const HomeRoute(children: [ServicesRoute()]),
            language: fromHome ? LanguageEnum.english : LanguageEnum.arabic,
            theme: fromHome ? ThemeMode.light : ThemeMode.dark,
            afterInjection: install,
          );
          final key = fromHome
              ? 'home-service-${visa ? 'visa' : 'attestation'}'
              : 'catalogue-service-${service.slug}';
          final target = find.byKey(ValueKey(key));
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(getIt<AppRouter>().current.name, ServiceDetailRoute.name);
          expect(
            fixture.adapter.requests.last.uri.path,
            '/api/services/${service.slug}',
          );
          expect(
            fixture.adapter.requests.last.headers['Authorization'],
            isNull,
          );
          expect(find.text('Introduction & details'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('service-check-visa')),
            visa ? findsOneWidget : findsNothing,
          );
          final steps = find.byType(ExpansionTile).last;
          await tester.ensureVisible(steps);
          await tester.tap(steps);
          await tester.pumpAndSettle();
          expect(find.text('First step'), findsOneWidget);
          expect(find.byKey(const ValueKey('service-adviser')), findsOneWidget);
          if (visa) {
            final check = find.byKey(const ValueKey('service-check-visa'));
            await tester.ensureVisible(check);
            await tester.pumpAndSettle();
            await tester.tap(check);
            await tester.pumpAndSettle();
            expect(getIt<AppRouter>().current.name, VisaRoute.name);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('retry reloads a failed public detail', (tester) async {
    failDetail = true;
    await pumpAuthApp(
      tester,
      route: ServiceDetailRoute(slug: 'document-attestation'),
      afterInjection: install,
    );
    failDetail = false;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
    await tester.pumpAndSettle();
    expect(find.text('Introduction & details'), findsOneWidget);
  });

  test(
    'invalid slugs and malformed or mismatched responses are rejected',
    () async {
      expect(PublicService.fromSlug('../profile'), isNull);
      final repository = ServiceDetailRepositoryImpl(remote);
      for (final data in [
        {'id': 6, 'name': 'Empty'},
        {'id': 0, 'name': 'Example', 'intro': 'text'},
        {'id': 6, 'name': 'Mismatch', 'intro': 'text', 'slug': 'different'},
      ]) {
        fixture.adapter.handler = (_) async => HomeFixtureAdapter.json(data);
        expect(
          (await repository.getDetail(PublicService.attestation.slug)).isLeft(),
          isTrue,
        );
      }
    },
  );
  for (final entry in ['catalogue', 'quick', 'search']) {
    testWidgets(
      'Passport Renewal opens from $entry without an unrelated application form',
      (tester) async {
        final arabic = entry == 'catalogue';
        fixture.adapter.handler = (r) async {
          if (r.path == 'services/category') {
            return HomeFixtureAdapter.json({'categories': []});
          }
          if (r.path == 'services') {
            return HomeFixtureAdapter.json({
              'services': [
                HomeFixtureAdapter.service(
                  19,
                  'passport-renewal',
                  'Passport Renewal',
                  'تجديد جواز السفر',
                ),
              ],
              'pagination': {
                'page': 1,
                'limit': 10,
                'total': 1,
                'has_more': false,
              },
            });
          }
          expect(r.path, 'services/passport-renewal');
          return HomeFixtureAdapter.json({
            'id': 19,
            'name': 'Passport Renewal',
            'intro': '<p>Renew your passport</p>',
            'stepsProcedure': 'Review documents',
          });
        };
        await pumpAuthApp(
          tester,
          route: entry == 'catalogue'
              ? const HomeRoute(children: [ServicesRoute()])
              : const HomeRoute(),
          language: arabic ? LanguageEnum.arabic : LanguageEnum.english,
          afterInjection: install,
        );
        if (entry == 'search') {
          final input = find.descendant(
            of: find.byKey(const ValueKey('home-search')),
            matching: find.byType(EditableText),
          );
          await tester.ensureVisible(input);
          await tester.enterText(input, 'passport');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          expect(
            fixture.adapter.requests.last.queryParameters['search'],
            'passport',
          );
        }
        final target = find.byKey(
          ValueKey(
            entry == 'catalogue'
                ? 'catalogue-service-passport-renewal'
                : 'home-service-api-19',
          ),
        );
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(fixture.adapter.requests.last.path, 'services/passport-renewal');
        expect(fixture.adapter.requests.last.headers['Authorization'], isNull);
        expect(find.text('Renew your passport'), findsOneWidget);
        expect(
          find.text(arabic ? 'تجديد جواز السفر' : 'Passport Renewal'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('service-start-application')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('service-check-visa')), findsNothing);
        expect(find.byKey(const ValueKey('service-adviser')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('invalid detail paths never reach the API', () async {
    final repository = ServiceDetailRepositoryImpl(remote);
    for (final slug in [
      '',
      '../profile',
      'foo?bar',
      'a/b',
      '%2e',
      'category',
      'https://example.org',
    ]) {
      expect((await repository.getDetail(slug)).isLeft(), isTrue);
    }
    expect(fixture.adapter.requests, isEmpty);
  });

  for (final language in LanguageEnum.values) {
    testWidgets('country dictionary loads, filters and opens in $language', (
      tester,
    ) async {
      final arabic = language == LanguageEnum.arabic;
      fixture.adapter.handler = (r) async {
        expect(r.path, 'active-country-dictionaries');
        return HomeFixtureAdapter.json({
          'data': [
            {
              'id': 1,
              'en_country_name': 'Angola',
              'ar_country_name': 'أنغولا',
              'en_get_nationality':
                  '<p>English text</p><script>ignored()</script>',
              'ar_get_nationality': 'النص العربي',
              'en_lose_nationality': 'Other text',
              'bibliography': 'References here',
              'status': 'active',
            },
            {'id': 2, 'en_country_name': 'Canada', 'ar_country_name': 'كندا'},
            {'id': 3, 'en_country_name': 'Hidden', 'status': 'inactive'},
          ],
        });
      };
      await pumpAuthApp(
        tester,
        route: ServiceDetailRoute(slug: 'country-dictionary'),
        language: language,
        afterInjection: install,
      );
      expect(fixture.adapter.requests.single.headers['Authorization'], isNull);
      expect(find.byType(ListTile), findsNWidgets(2));
      final input = find.byKey(const ValueKey('dictionary-search'));
      await tester.enterText(input, 'zzzzz');
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNothing);
      await tester.enterText(input, arabic ? 'ang' : 'أنغ');
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsOneWidget);
      await tester.tap(find.text(arabic ? 'أنغولا' : 'Angola'));
      await tester.pumpAndSettle();
      expect(
        find.text(arabic ? 'النص العربي' : 'English text'),
        findsOneWidget,
      );
      expect(find.text('References here'), findsOneWidget);
      expect(fixture.adapter.requests, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }
}
