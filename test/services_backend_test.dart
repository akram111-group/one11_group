import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'dart:async';
import 'package:one11_group/features/home/presentation/blocs/home_search/home_search_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import 'package:one11_group/features/services/data/repositories/services_repository_impl.dart';
import 'package:one11_group/features/services/domain/entities/service_catalogue.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/features/services/presentation/blocs/services/services_bloc.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeBackendFixture fixture;
  late ServicesRepositoryImpl repository;
  const filters = [
    {'id': 9, 'en_name': 'Legal', 'ar_name': 'استشارات'},
    {'id': 'information', 'en_name': 'Information', 'ar_name': 'معلومات'},
  ];
  const rows = [
    {
      'id': 6,
      'slug': 'document-attestation',
      'en_name': 'Attestation',
      'ar_name': null,
      'category_id': 9,
      'is_popular': 1,
      'mobile_image': 'images/mobile.webp',
      'image': 'images/web.webp',
    },
    {
      'id': 52,
      'slug': 'visa-information',
      'en_name': 'Visa Information',
      'ar_name': 'معلومات التأشيرة',
      'category_id': null,
      'mobile_image': '',
      'image': 'https://cdn.example.com/visa.png',
    },
    {
      'id': 50,
      'slug': 'uncategorized',
      'en_name': 'Additional service',
      'category_id': null,
      'route': '/ignored',
    },
  ];
  ResponseBody json(Object body) => HomeFixtureAdapter.json(body);
  setUp(() {
    HydratedBloc.storage = MemoryBlocStorage();
    addTearDown(() async {
      await HydratedBloc.storage.close();
      HydratedBloc.storage = null;
    });
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    fixture = HomeBackendFixture();
    fixture.adapter.handler = (request) async =>
        request.path == 'services/category'
        ? json({'categories': filters})
        : json({'services': rows});
    repository = ServicesRepositoryImpl(
      ServicesRemoteDataSource(fixture.dio, fixture.configuration),
      fixture.configuration,
      fixture.auth,
    );
  });
  tearDown(() async {
    await resetInjection();
    fixture.close();
  });

  final estate = {
    ...HomeFixtureAdapter.service(13, 'real-estate', 'Real Estate', 'العقارات'),
    'category_id': 9,
  };
  final alias = HomeFixtureAdapter.service(
    98,
    'real-state-2',
    'Real Estate',
    'العقارات',
  );
  final unrelated = HomeFixtureAdapter.service(
    99,
    'other-company',
    'Real Estate',
    'العقارات',
  );

  for (final reversed in [true, false]) {
    test(
      'Real Estate prefers the original across categories and Quick Access, reversed=$reversed',
      () async {
        final cards = [
          if (reversed) alias,
          estate,
          if (!reversed) alias,
          unrelated,
        ];
        fixture.adapter.handler = (request) async =>
            request.path == 'services/category'
            ? json({'categories': filters})
            : json({'services': cards});
        final all = (await repository.getCatalogue()).getOrElse(
          () => fail('catalogue'),
        );
        expect(all.services.map((s) => s.id), ['real-estate', 'other-company']);
        expect(all.services.first.category.id, '9');
        final quick = (await fixture.repository.getOverview()).getOrElse(
          () => fail('home'),
        );
        expect(quick.services.map((s) => s.id), [13, 99]);
      },
    );

    test(
      'Real Estate deduplicates pages and preserves pagination, reversed=$reversed',
      () async {
        final search = HomeSearchBloc(repository: fixture.repository);
        addTearDown(search.close);
        fixture.adapter.handler = (r) async {
          final page = r.queryParameters['page'];
          return json({
            'services': [(page == 1) == reversed ? alias : estate],
            'pagination': {
              'total': 2,
              'has_more': page == 1,
              'page': page,
              'limit': 10,
            },
          });
        };
        search.add(HomeSearchQueryChanged('estate'));
        search.add(HomeSearchSubmitted());
        await pumpEventQueue();
        expect(search.state.data!.services.single.key, 'realEstate');
        search.add(HomeSearchNextPageRequested());
        await pumpEventQueue();
        expect(search.state.data!.services.single.slug, 'real-estate');
        expect(search.state.data!.hasMore, isFalse);
      },
    );
  }

  testWidgets('an alias-only result still opens the property browser', (
    tester,
  ) async {
    fixture.adapter.handler = (r) async => r.path == 'services/category'
        ? json({'categories': filters})
        : json({
            'services': [alias],
          });
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [ServicesRoute()]),
      afterInjection: () async {
        await getIt.unregister<ServicesRepository>();
        getIt.registerSingleton<ServicesRepository>(repository);
      },
    );
    final card = find.byKey(const ValueKey('catalogue-service-real-state-2'));
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, RealEstateRoute.name);
  });
  test('production wiring selects the remote service repository', () async {
    await configureInjection('dev');
    expect(getIt<ServicesRepository>(), isA<ServicesRepositoryImpl>());
  });

  test(
    'full guest catalogue, bilingual fallback, artwork and virtual grouping',
    () async {
      final all = (await repository.getCatalogue()).getOrElse(
        () => fail('catalogue failed'),
      );
      expect(
        fixture.adapter.requests.map((r) => r.uri.path),
        unorderedEquals(['/api/services/category', '/api/services']),
      );
      for (final r in fixture.adapter.requests) {
        expect(r.method, 'GET');
        expect(r.queryParameters, isEmpty);
        expect(r.headers['Accept'], 'application/json');
        expect(r.headers['Authorization'], isNull);
      }
      expect(all.categories.map((c) => c.id), ['9', 'information']);
      expect(all.services.map((s) => s.serviceId), [6, 52, 50]);
      final first = all.services.first;
      expect(first.featured, isTrue);
      expect(first.label(true), 'Attestation');
      expect(first.image!.queryParameters['file'], 'images/mobile.webp');
      final visa = all.services[1];
      expect(visa.category, all.categories.last);
      expect(visa.action, ServiceAction.visaInformation);
      expect(visa.label(true), 'معلومات التأشيرة');
      expect(visa.image.toString(), 'https://cdn.example.com/visa.png');
      expect(all.services.last.category, ServiceCategory.other);
      expect(all.services.last.image, isNull);
      expect(all.services.clear, throwsUnsupportedError);
    },
  );

  test(
    'signed-in refresh includes bearer, category and trimmed query, with no Home filters',
    () async {
      final storage = TokenStorage(const FlutterSecureStorage());
      await fixture.auth.signIn(
        const SessionTokens(accessToken: 'fixture-only'),
      );
      fixture.dio.interceptors.add(
        AuthInterceptor(storage, fixture.auth, fixture.configuration.baseUrl),
      );
      await repository.getCatalogue(
        category: const ServiceCategory('9'),
        query: '  طلب  ',
        fresh: true,
      );
      final request = fixture.adapter.requests.singleWhere(
        (r) => r.path == 'services',
      );
      expect(request.headers['Authorization'], 'Bearer fixture-only');
      expect(request.queryParameters, {
        'category': '9',
        'search': 'طلب',
        'fresh': 1,
      });
      expect(
        fixture.adapter.requests
            .singleWhere((r) => r.path == 'services/category')
            .queryParameters,
        isEmpty,
      );
    },
  );

  test(
    'empty list is valid, malformed data and duplicate identities fail without design fallback',
    () async {
      for (final payload in [
        {'services': []},
        {
          'services': [rows.first, rows.first],
        },
        {
          'services': [null],
        },
        {
          'services': [
            {'id': 44, 'slug': 'bad/path', 'en_name': 'Bad'},
          ],
        },
        {'unexpected': []},
      ]) {
        fixture.adapter.handler = (_) async => json(payload);
        final result = await repository.getCatalogue(
          categories: const [ServiceCategory('9')],
        );
        expect(result.isRight(), payload['services']?.isEmpty == true);
      }
      fixture.adapter.handler = (_) async => json({
        'categories': [filters.first, filters.first],
        'services': rows,
      });
      expect((await repository.getCatalogue()).isLeft(), isTrue);
    },
  );

  test('session changes reject a pending catalogue', () async {
    final response = Completer<ResponseBody>();
    fixture.adapter.handler = (_) => response.future;
    final pending = repository.getCatalogue(
      categories: const [ServiceCategory('9')],
    );
    await fixture.auth.signOut();
    response.complete(json({'services': rows}));
    expect((await pending).isLeft(), isTrue);
  });

  test(
    'changing filters ignores late responses and refresh keeps the current rows on failure',
    () async {
      final bloc = ServicesBloc(servicesRepository: repository);
      addTearDown(bloc.close);
      bloc.add(ServicesRequested());
      await bloc.stream.firstWhere(
        (s) => s is ServicesSuccessful || s is ServicesFailure,
      );
      final pending = Completer<ResponseBody>();
      fixture.adapter.handler = (r) async =>
          r.queryParameters['category'] == '9'
          ? pending.future
          : json({
              'services': [rows[1]],
            });
      bloc.add(ServicesCategorySelected(bloc.categories.first));
      bloc.add(ServicesCategorySelected(bloc.categories.last));
      await bloc.stream.firstWhere((s) => s.data != null);
      pending.complete(
        json({
          'services': [rows.first],
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.data!.services.single.id, 'visa-information');
      fixture.adapter.handler = (_) async =>
          HomeFixtureAdapter.json({}, status: 503);
      bloc.add(ServicesRequested(fresh: true));
      await bloc.stream.firstWhere(
        (s) => s is ServicesSuccessful || s is ServicesFailure,
      );
      expect(bloc.state.failure, isNotNull);
      expect(bloc.state.data!.services.single.id, 'visa-information');
    },
  );

  testWidgets(
    'server-driven Arabic filters and country search keep API matches even when the title differs',
    (tester) async {
      fixture.adapter.handler = (r) async {
        if (r.path == 'services/category') return json({'categories': filters});
        final list = r.queryParameters['category'] == 'information'
            ? [rows[1]]
            : rows;
        return json({
          'services': [
            for (final item in list)
              {...item, 'image': null, 'mobile_image': null},
          ],
        });
      };
      await pumpAuthApp(
        tester,
        route: const HomeRoute(children: [ServicesRoute()]),
        language: LanguageEnum.arabic,
        theme: ThemeMode.dark,
        afterInjection: () async {
          await getIt.unregister<ServicesRepository>();
          getIt.registerSingleton<ServicesRepository>(repository);
        },
      );
      expect(find.text('خدمات أخرى'), findsOneWidget);
      expect(find.text('Attestation'), findsOneWidget);
      final info = find.byKey(const ValueKey('services-filter-information'));
      await tester.ensureVisible(info);
      await tester.tap(info);
      await tester.pumpAndSettle();
      expect(find.text('Attestation'), findsNothing);
      final field = find.descendant(
        of: find.byKey(const ValueKey('services-search')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field, '  مالطا ');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(fixture.adapter.requests.last.queryParameters, {
        'search': 'مالطا',
        'category': 'information',
      });
      expect(
        fixture.adapter.requests.where((r) => r.path == 'services/category'),
        hasLength(1),
      );
      expect(find.text('معلومات التأشيرة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
