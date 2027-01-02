import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/home/presentation/blocs/home_search/home_search_bloc.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HomeBackendFixture fixture;
  setUp(() => fixture = HomeBackendFixture());
  tearDown(() => fixture.close());

  test(
    'quick access uses public services and keeps pending marketing static',
    () async {
      final value = (await fixture.repository.getOverview()).getOrElse(
        () => throw StateError('Home failed'),
      );
      expect(value.services.map((s) => s.id), [3, 6, 13, 42]);
      expect(value.services.first.englishName, 'Citizenship by Investment');
      expect(value.services.first.arabicName, isNotEmpty);
      expect(value.programmes, 12);
      expect(value.countries, 40);
      expect(value.yearsExperience, 15);
      final request = fixture.adapter.requests.single;
      expect(request.path, 'services');
      expect(request.queryParameters, {'quick_access': 1, 'limit': 4});
      expect(request.headers['Accept'], 'application/json');
      await fixture.repository.getOverview(fresh: true);
      expect(fixture.adapter.requests.last.queryParameters, {
        'quick_access': 1,
        'limit': 4,
        'fresh': 1,
      });
    },
  );

  test(
    'unlocked sessions may personalize Home while guest access stays public',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = TokenStorage(const FlutterSecureStorage());
      final auth = AuthBloc(storage: storage);
      addTearDown(auth.close);
      await auth.signIn(
        const SessionTokens(accessToken: 'fixture-private-token'),
      );
      fixture.dio.interceptors.add(
        AuthInterceptor(storage, auth, fixture.configuration.baseUrl),
      );
      await fixture.repository.getOverview();
      await fixture.repository.searchServices('passport');
      for (final request in fixture.adapter.requests) {
        expect(
          request.headers.keys.any((k) => k.toLowerCase() == 'authorization'),
          isTrue,
        );
      }
      expect(auth.state, AuthStatus.authenticated);
    },
  );

  test(
    'search trims query and requests bounded backend pagination without quick-access filter',
    () async {
      final value = (await fixture.repository.searchServices(
        '  passport  ',
        page: 2,
      )).getOrElse(() => throw StateError('Search failed'));
      expect(fixture.adapter.requests.single.queryParameters, {
        'search': 'passport',
        'limit': 10,
        'page': 2,
      });
      expect(value.page, 2);
      expect(value.hasMore, isFalse);
    },
  );

  test('empty live list stays empty without design-card fallback', () async {
    fixture.adapter.handler = (_) async =>
        HomeFixtureAdapter.json({'services': []});
    final value = (await fixture.repository.getOverview()).getOrElse(
      () => throw StateError('Home failed'),
    );
    expect(value.services, isEmpty);
  });

  test(
    'mobile image wins, blank mobile uses general image, null Arabic falls back in presentation',
    () async {
      final row = HomeFixtureAdapter.cards.first;
      row['mobile_image'] = 'images/mobile-services/card.webp';
      row['image'] = 'https://cdn.example.com/card.webp';
      row['ar_name'] = null;
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'services': [row],
      });
      var value = (await fixture.repository.getOverview()).getOrElse(
        () => throw StateError('Home failed'),
      );
      expect(value.services.single.image!.path, '/api/open-file');
      expect(
        value.services.single.image!.queryParameters['file'],
        row['mobile_image'],
      );
      expect(value.services.single.arabicName, '');
      row['mobile_image'] = '';
      value = (await fixture.repository.getOverview()).getOrElse(
        () => throw StateError('Home failed'),
      );
      expect(value.services.single.image.toString(), row['image']);
    },
  );

  test(
    'malicious image schemes and backend routes are not used as navigation',
    () async {
      final row = HomeFixtureAdapter.cards.first
        ..['mobile_image'] = 'javascript:alert(1)'
        ..['route'] = 'https://untrusted.invalid/';
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'services': [row],
      });
      final value = (await fixture.repository.getOverview()).getOrElse(
        () => throw StateError('Home failed'),
      );
      expect(value.services.single.image, isNull);
      expect(value.services.single.slug, 'citizenship-by-investment');
    },
  );

  for (final bad in [
    null,
    [],
    {},
    {'services': null},
    {
      'services': [null],
    },
    {
      'services': [
        {'id': 1},
      ],
    },
    {
      'services': [
        HomeFixtureAdapter.cards.first,
        HomeFixtureAdapter.cards.first,
      ],
    },
  ]) {
    test('invalid catalogue fails with mapped failure: $bad', () async {
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json(bad);
      expect((await fixture.repository.getOverview()).isLeft(), isTrue);
    });
  }
  for (final status in [401, 403, 404, 422, 500, 503]) {
    test('HTTP $status is mapped without falling back to fake cards', () async {
      fixture.adapter.handler = (_) async =>
          HomeFixtureAdapter.json({'message': 'Failure'}, status: status);
      expect((await fixture.repository.getOverview()).isLeft(), isTrue);
    });
  }
  test(
    'missing pagination is rejected and empty valid search succeeds',
    () async {
      fixture.adapter.handler = (_) async =>
          HomeFixtureAdapter.json({'services': []});
      expect(
        (await fixture.repository.searchServices('passport')).isLeft(),
        isTrue,
      );
      fixture.adapter.handler = null;
      final value = (await fixture.repository.searchServices(
        'empty',
      )).getOrElse(() => throw StateError('Search failed'));
      expect(value.services, isEmpty);
      expect(value.hasMore, isFalse);
    },
  );

  test(
    'a stale load-more tap cannot leave a new search loading forever',
    () async {
      final bloc = HomeSearchBloc(repository: fixture.repository);
      addTearDown(bloc.close);
      final result = bloc.stream.firstWhere(
        (state) => state is HomeSearchSuccessful,
      );
      bloc.add(HomeSearchQueryChanged('passport'));
      bloc.add(HomeSearchNextPageRequested());
      await result.timeout(const Duration(seconds: 3));
      expect(fixture.adapter.requests, hasLength(1));
      expect(
        fixture.adapter.requests.single.queryParameters['search'],
        'passport',
      );
      expect(bloc.state.data!.page, 1);
    },
  );

  test('debounce sends only final query; load-more deduplicates IDs', () async {
    final bloc = HomeSearchBloc(repository: fixture.repository);
    addTearDown(bloc.close);
    bloc.add(HomeSearchQueryChanged('p'));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    bloc.add(HomeSearchQueryChanged('passport'));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(fixture.adapter.requests, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(fixture.adapter.requests, hasLength(1));
    expect(bloc.state.data!.services, hasLength(10));
    bloc.add(HomeSearchNextPageRequested());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await pumpEventQueue();
    expect(bloc.state.data!.services, hasLength(11));
    expect(bloc.state.data!.hasMore, isFalse);
  });

  test('query switch and clearing ignore delayed responses', () async {
    final responses = <Completer<ResponseBody>>[];
    fixture.adapter.handler = (_) {
      final response = Completer<ResponseBody>();
      responses.add(response);
      return response.future;
    };
    final bloc = HomeSearchBloc(repository: fixture.repository);
    addTearDown(bloc.close);
    bloc.add(HomeSearchQueryChanged('old'));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    bloc.add(HomeSearchQueryChanged('new'));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    responses.last.complete(
      HomeFixtureAdapter.json({
        'services': [],
        'pagination': {'page': 1, 'limit': 10, 'total': 0, 'has_more': false},
      }),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.query, 'new');
    expect(bloc.state, isA<HomeSearchSuccessful>());
    bloc.add(HomeSearchQueryChanged(''));
    responses.first.complete(
      HomeFixtureAdapter.json({
        'services': HomeFixtureAdapter.cards,
        'pagination': {'page': 1, 'limit': 10, 'total': 4, 'has_more': false},
      }),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.query, '');
    expect(bloc.state.data, isNull);
  });
}
