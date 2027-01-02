import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/core/utils/files/profile_image_url.dart';
import 'package:one11_group/features/news/presentation/news_startup.dart';
import 'package:one11_group/features/calculator/data/datasources/calculator_remote_datasource.dart';
import 'package:one11_group/features/calculator/data/repositories/calculator_repository_impl.dart';
import 'package:one11_group/features/calculator/presentation/blocs/calculator_selection/calculator_selection_bloc.dart';
import 'package:one11_group/features/citizenship/data/datasources/citizenship_remote_datasource.dart';
import 'package:one11_group/features/citizenship/data/repositories/citizenship_repository_impl.dart';
import 'package:one11_group/features/citizenship/presentation/blocs/citizenship_countries/citizenship_countries_bloc.dart';
import 'package:one11_group/features/news/data/datasources/news_remote_datasource.dart';
import 'package:one11_group/features/news/data/repositories/news_repository_impl.dart';
import 'package:one11_group/features/news/presentation/blocs/news_list/news_list_bloc.dart';
import 'package:one11_group/features/citizenship/presentation/blocs/citizenship_country_details/citizenship_country_details_bloc.dart';
import 'package:one11_group/features/real_estate/data/datasources/real_estate_remote_datasource.dart';
import 'package:one11_group/features/real_estate/data/repositories/real_estate_repository_impl.dart';
import 'package:one11_group/features/real_estate/presentation/blocs/property_details/property_details_bloc.dart';
import '../integration_test/fixtures/content_backend_fixture.dart';

void main() {
  final config = ContentFixtureConfiguration();
  late ContentFixtureAdapter adapter;
  late Dio dio;
  final json = ContentFixtureAdapter.json;
  NewsListBloc news() => NewsListBloc(
    newsRepository: NewsRepositoryImpl(
      NewsRemoteDataSource(dio, config),
      config,
    ),
  );
  CalculatorSelectionBloc calculator() => CalculatorSelectionBloc(
    calculatorRepository: CalculatorRepositoryImpl(
      CalculatorRemoteDataSource(dio, config),
      config,
    ),
  );
  CitizenshipCountriesBloc citizenship() => CitizenshipCountriesBloc(
    citizenshipRepository: CitizenshipRepositoryImpl(
      CitizenshipRemoteDataSource(dio, config),
      config,
    ),
  );

  setUp(() {
    HydratedBloc.storage = MemoryBlocStorage();
    adapter = ContentFixtureAdapter();
    dio = Dio(BaseOptions(baseUrl: config.baseUrl))
      ..httpClientAdapter = adapter;
    adapter.handler = (r) async => json({
      'data': r.path == 'active-news'
          ? [
              {
                ...ContentFixtureAdapter.newsRow(1),
                'thumbnail': 'files/first.png',
              },
              {
                ...ContentFixtureAdapter.newsRow(2),
                'thumbnail': 'https://example.com/a?token=private',
              },
            ]
          : [
              {'id': 17, 'name': 'Residency'},
            ],
    });
  });
  tearDown(() async {
    dio.close(force: true);
    await HydratedBloc.storage.close();
    HydratedBloc.storage = null;
  });

  test('overlapping News screens share only the current public read', () async {
    final repository = NewsRepositoryImpl(
      NewsRemoteDataSource(dio, config),
      config,
    );
    final initial = repository.getCatalogue();
    expect(repository.getCatalogue(), same(initial));
    expect((await initial).isRight(), isTrue);
    expect(adapter.requests, hasLength(2));
    await repository.getCatalogue();
    expect(adapter.requests, hasLength(4));
  });

  test(
    'metered startup skips speculative News but opening still works',
    () async {
      final startup = NewsStartup(news, prefetchAllowed: ValueNotifier(false));
      startup.prepare();
      expect(adapter.requests, isEmpty);
      final bloc = startup.take()..add(const NewsListStarted());
      await bloc.stream.firstWhere((state) => state is NewsListSuccessful);
      expect(adapter.requests, hasLength(2));
      await bloc.close();
      startup.dispose();
    },
  );

  test(
    'News starts when Wi-Fi arrives and only warms the first cover once',
    () async {
      final allowed = ValueNotifier(false);
      final warmed = <String>[];
      final startup = NewsStartup(
        news,
        prefetchAllowed: allowed,
        loadImage: (url) async => warmed.add(url),
      );
      addTearDown(startup.dispose);
      startup.prepare();
      await pumpEventQueue();
      expect(adapter.requests, isEmpty);
      allowed.value = true;
      await pumpEventQueue();
      expect(warmed, hasLength(1));
      expect(
        Uri.parse(warmed.single).queryParameters['file'],
        'files/first.png',
      );
      allowed.value = false;
      allowed.value = true;
      startup.prepare();
      await pumpEventQueue();
      expect(adapter.requests, hasLength(2));
      expect(warmed, hasLength(1));
    },
  );

  test('losing Wi-Fi during the News read defers only the image', () async {
    final allowed = ValueNotifier(true);
    final response = Completer<ResponseBody>();
    adapter.handler = (r) async =>
        r.path == 'active-news' ? response.future : json({'data': []});
    final warmed = <String>[];
    final startup = NewsStartup(
      news,
      prefetchAllowed: allowed,
      loadImage: (url) async => warmed.add(url),
    );
    addTearDown(startup.dispose);
    startup.prepare();
    await pumpEventQueue();
    expect(adapter.requests, hasLength(2));
    allowed.value = false;
    response.complete(
      json({
        'data': [
          {...ContentFixtureAdapter.newsRow(1), 'thumbnail': 'files/first.png'},
        ],
      }),
    );
    await pumpEventQueue();
    expect(warmed, isEmpty);
    allowed.value = true;
    await pumpEventQueue();
    expect(warmed, hasLength(1));
    expect(adapter.requests, hasLength(2));
  });

  test(
    'an opened or disposed News startup never retries in the background',
    () async {
      final allowed = ValueNotifier(false);
      final first = NewsStartup(news, prefetchAllowed: allowed)..prepare();
      final second = NewsStartup(news, prefetchAllowed: allowed)..prepare();
      final taken = first.take();
      second.dispose();
      allowed.value = true;
      await pumpEventQueue();
      expect(adapter.requests, isEmpty);
      await taken.close();
      first.dispose();
    },
  );

  test(
    'opening News while the cover decodes releases temporary Home slots immediately',
    () async {
      final transfer = Completer<void>();
      final activity = <bool>[];
      final startup = NewsStartup(
        news,
        onCoverActivity: activity.add,
        loadImage: (_) => transfer.future,
      )..prepare();
      addTearDown(startup.dispose);
      await pumpEventQueue();
      expect(activity, [true]);
      final bloc = startup.take();
      expect(activity, [true, false]);
      transfer.complete();
      await pumpEventQueue();
      expect(activity, [true, false]);
      expect(adapter.requests, hasLength(2));
      await bloc.close();
    },
  );

  test(
    'a failed preload releases slots and can retry after reconnection',
    () async {
      final allowed = ValueNotifier(true);
      final activity = <bool>[];
      var attempts = 0;
      final startup = NewsStartup(
        news,
        prefetchAllowed: allowed,
        onCoverActivity: activity.add,
        loadImage: (_) async {
          if (++attempts == 1) throw Exception('offline');
        },
      )..prepare();
      addTearDown(startup.dispose);
      await pumpEventQueue();
      expect(activity, [true, false]);
      allowed.value = false;
      allowed.value = true;
      await pumpEventQueue();
      expect(activity, [true, false, true, false]);
      expect(adapter.requests, hasLength(2));
    },
  );

  test('direct public images take priority with storage paths as fallback', () {
    final base = Uri.parse(config.baseUrl);
    const cdn = 'https://cdn.example.org/mobile/example.webp';
    expect(
      serviceCardImage({
        'mobile_image_url': cdn,
        'mobile_image': 'images/example.webp',
      }, base).toString(),
      cdn,
    );
    for (final value in [
      'http://example.org/img',
      'invalid',
      'https://example.org/a?sig=s',
      'https://user@example.org/img',
    ]) {
      expect(
        serviceCardImage({
          'mobile_image_url': value,
          'mobile_image': 'images/example.webp',
        }, base)!.queryParameters['file'],
        'images/example.webp',
      );
    }
    expect(
      serviceCardImage({
        'mobile_image': 'images/example.webp',
        'image_url': cdn,
      }, base)!.queryParameters['file'],
      'images/example.webp',
    );
  });

  test(
    'startup warms one cover, then automatic opens use the same public data until manual refresh',
    () async {
      adapter.handler = (r) async => json({
        'data': r.path == 'active-news'
            ? [
                {
                  ...ContentFixtureAdapter.newsRow(1),
                  'thumbnail_url': 'https://cdn.example.org/news.webp',
                  'thumbnail': 'files/news.png',
                },
                {
                  ...ContentFixtureAdapter.newsRow(2),
                  'thumbnail': 'files/other.png',
                },
              ]
            : [],
      });
      final images = <String>[];
      final ready = Completer<void>();
      final startup = NewsStartup(
        news,
        loadImage: (url) async {
          images.add(url);
          ready.complete();
        },
      );
      addTearDown(startup.dispose);
      startup.prepare();
      startup.prepare();
      await ready.future.timeout(const Duration(seconds: 3));
      final first = startup.take();
      expect(first.hasRecentCatalogue, isTrue);
      first.add(const NewsListStarted());
      await pumpEventQueue();
      expect(images, ['https://cdn.example.org/news.webp']);
      expect(adapter.requests, hasLength(2));
      await first.close();
      final next = startup.take();
      addTearDown(next.close);
      expect(next.hasRecentCatalogue, isTrue);
      next.add(const NewsListStarted());
      await pumpEventQueue();
      expect(adapter.requests, hasLength(2));
      await next.refresh();
      expect(adapter.requests, hasLength(4));
    },
  );

  test(
    'opening News during startup shares the request, and a slow response does not trigger another preload',
    () async {
      final response = Completer<ResponseBody>();
      adapter.handler = (r) async =>
          r.path == 'active-news' ? response.future : json({'data': []});
      final images = <String>[];
      final startup = NewsStartup(
        news,
        loadImage: (url) async {
          images.add(url);
        },
      );
      addTearDown(startup.dispose);
      startup.prepare();
      await pumpEventQueue();
      final opened = startup.take();
      addTearDown(opened.close);
      expect(opened.state, isA<NewsListLoading>());
      startup.prepare();
      final complete = opened.refresh();
      response.complete(
        json({
          'data': [
            {
              ...ContentFixtureAdapter.newsRow(1),
              'thumbnail': 'files/image.png',
            },
          ],
        }),
      );
      await complete;
      expect(opened.state, isA<NewsListSuccessful>());
      expect(adapter.requests, hasLength(2));
      expect(images, isEmpty);
    },
  );

  test(
    'missing signed images and stale data allow automatic refresh',
    () async {
      final first = news();
      await first.refresh();
      final token = first.storageToken;
      await first.close();
      final restored = news();
      expect(restored.hasRecentCatalogue, isFalse);
      await restored.close();
      final snapshot =
          Map<String, dynamic>.from(HydratedBloc.storage.read(token) as Map)
            ..remove('refreshImages')
            ..['saved'] = DateTime.now()
                .subtract(const Duration(minutes: 6))
                .millisecondsSinceEpoch;
      await HydratedBloc.storage.write(token, snapshot);
      final stale = news();
      addTearDown(stale.close);
      expect(stale.hasRecentCatalogue, isFalse);
      stale.add(const NewsListStarted());
      await stale.stream
          .firstWhere((state) => state is NewsListSuccessful)
          .timeout(const Duration(seconds: 3));
      expect(adapter.requests, hasLength(4));
    },
  );

  test('News cards survive closing and reopening on-disk storage', () async {
    final directory = await Directory.systemTemp.createTemp('news-storage-');
    Future<Storage> open() => HydratedStorage.build(
      storageDirectory: HydratedStorageDirectory(directory.path),
    );
    try {
      HydratedBloc.storage = await open();
      final first = news();
      await first.refresh();
      await first.close();
      await HydratedBloc.storage.close();
      HydratedBloc.storage = await open();
      final restored = news();
      final data = restored.state.catalogue;
      await restored.close();
      expect(
        data!.articles.first.image!.queryParameters['file'],
        'files/first.png',
      );
      expect(data.categories.single.name, 'Residency');
      expect(data.articles.first.category, same(data.categories.single));
    } finally {
      await HydratedBloc.storage.close();
      await directory.delete(recursive: true);
    }
  });

  test(
    'news restores public cards and categories during a slow refresh and replaces removed articles',
    () async {
      final first = news();
      await first.refresh();
      final token = first.storageToken;
      expect(token, endsWith(config.baseUrl));
      final raw = jsonEncode(HydratedBloc.storage.read(token));
      expect(raw, isNot(contains('private')));
      expect(raw, isNot(contains('en_content')));
      expect(raw, isNot(contains('<p>')));
      await first.close();
      final second = news();
      addTearDown(second.close);
      final data = second.state.catalogue!;
      expect(data.articles, hasLength(2));
      expect(data.articles.first.category, same(data.categories.single));
      expect(data.articles.first.arabicTitle, 'عنوان الخبر 1');
      expect(
        data.articles.first.image!.queryParameters['file'],
        'files/first.png',
      );
      expect(data.articles.first.summary, 'Overview');
      expect(data.articles.last.image, isNull);
      expect(data.articles.last.summary, isNull);
      final pending = Completer<ResponseBody>();
      adapter.handler = (r) async =>
          r.path == 'active-news' ? pending.future : json({'data': []});
      final refresh = second.refresh();
      await second.stream.firstWhere((s) => s is NewsListLoading);
      expect(second.state.catalogue, same(data));
      pending.complete(json({'data': []}));
      await refresh;
      expect(second.state, isA<NewsListEmpty>());
      final third = news();
      addTearDown(third.close);
      expect(third.state.catalogue!.articles, isEmpty);
    },
  );

  test(
    'news refresh failure preserves cards and does not extend the saved time',
    () async {
      final first = news();
      await first.refresh();
      final token = first.storageToken;
      final snapshot = Map<String, dynamic>.from(
        HydratedBloc.storage.read(token) as Map,
      );
      snapshot['saved'] = DateTime.now()
          .subtract(const Duration(hours: 3))
          .millisecondsSinceEpoch;
      await HydratedBloc.storage.write(token, snapshot);
      await first.close();
      adapter.handler = (_) async => json({}, status: 503);
      final second = news();
      addTearDown(second.close);
      await second.refresh();
      expect(second.state, isA<NewsListFailure>());
      expect(second.state.catalogue!.articles, hasLength(2));
      expect(HydratedBloc.storage.read(token)['saved'], snapshot['saved']);
    },
  );

  test('expired and malformed snapshots are ignored', () async {
    final first = news();
    await first.refresh();
    final key = first.storageToken;
    await first.close();
    final snapshot = Map<String, dynamic>.from(
      HydratedBloc.storage.read(key) as Map,
    );
    await HydratedBloc.storage.write(key, {...snapshot, 'saved': 0});
    final expired = news();
    expect(expired.state.catalogue, isNull);
    await expired.close();
    await HydratedBloc.storage.write(key, {
      ...snapshot,
      'articles': [42],
    });
    final invalid = news();
    addTearDown(invalid.close);
    expect(invalid.state.catalogue, isNull);
    await invalid.refresh();
    expect(invalid.state, isA<NewsListSuccessful>());
  });

  test(
    'Calculator restores flags and the default instead of the user choice',
    () async {
      adapter.handler = (_) async => json([
        {
          'id': 7,
          'en_country_name': 'Example',
          'img': r'images\Flags\example.png',
        },
        {
          'id': 8,
          'en_country_name': 'Saint Kitts and Nevis',
          'img': r'images\Flags\default.png',
        },
      ]);
      final first = calculator()..add(CalculatorSelectionRequested());
      await first.stream.firstWhere((s) => s is CalculatorSelectionSuccessful);
      expect(first.state.data!.selectedIds, {'8'});
      first.add(CalculatorProgrammeSelected('7'));
      await first.stream.firstWhere(
        (s) => s.data?.selectedIds.contains('7') == true,
      );
      await first.close();
      final restored = calculator();
      addTearDown(restored.close);
      expect(restored.state.data!.selectedIds, {'8'});
      expect(
        restored.state.data!.catalogue.programmes
            .singleWhere((item) => item.id == '7')
            .image
            .queryParameters['file'],
        'images/Flags/example.png',
      );
    },
  );

  test(
    'Citizenship restores country cards without long bodies and keeps them on refresh failure',
    () async {
      adapter.handler = (r) async => r.path.startsWith('services/')
          ? json({'id': 3})
          : json({
              'getFlags': [
                {
                  'id': 7,
                  'service_id': 3,
                  'country_name': 'Example',
                  'image': 'images/Flags/example.png',
                  'details': 'Long text',
                },
              ],
            });
      final first = citizenship()
        ..add(const CitizenshipCountriesFetchRequested());
      await first.stream.firstWhere((s) => s is CitizenshipCountriesSuccessful);
      expect(
        jsonEncode(HydratedBloc.storage.read(first.storageToken)),
        isNot(contains('Long text')),
      );
      await first.close();
      final restored = citizenship();
      addTearDown(restored.close);
      expect(
        restored.state.data!.single.image.queryParameters['file'],
        'images/Flags/example.png',
      );
      adapter.handler = (_) async => json({}, status: 503);
      restored.add(const CitizenshipCountriesFetchRequested());
      await restored.stream.firstWhere((s) => s is CitizenshipCountriesFailure);
      expect(restored.state.data!.single.name.english, 'Example');
    },
  );

  test(
    'a property preview matches its slug and disappears if the detail request fails',
    () async {
      final repo = RealEstateRepositoryImpl(
        RealEstateRemoteDataSource(dio, config),
        config,
      );
      adapter.handler = (_) async => json({
        'data': [
          {
            'id': 1,
            'slug': 'one',
            'title_en': 'Example',
            'country': {'code': 'gr', 'name_en': 'Greece'},
            'photo': {'url': 'images/one.jpg'},
          },
        ],
        'current_page': 1,
        'last_page': 1,
      });
      await repo.getProperties('gr');
      expect(repo.previewFor('another'), isNull);
      final detail = PropertyDetailsBloc(realEstateRepository: repo);
      addTearDown(detail.close);
      final response = Completer<ResponseBody>();
      adapter.handler = (_) => response.future;
      detail.add(const PropertyDetailsFetchRequested(propertyId: 'one'));
      final loading = await detail.stream.first as PropertyDetailsLoading;
      expect(
        loading.preview!.images.single.queryParameters['file'],
        'images/one.jpg',
      );
      expect(loading.data, isNull);
      response.complete(json({}, status: 404));
      expect(await detail.stream.first, isA<PropertyDetailsFailure>());
      expect(detail.state.data, isNull);
    },
  );

  test(
    'Citizenship preview uses the selected country until fresh details arrive',
    () async {
      final repo = CitizenshipRepositoryImpl(
        CitizenshipRemoteDataSource(dio, config),
        config,
      );
      ResponseBody flags(String image) => json({
        'getFlags': [
          {'id': 7, 'service_id': 3, 'country_name': 'Example', 'image': image},
        ],
      });
      adapter.handler = (r) async => r.path.startsWith('services/')
          ? json({'id': 3})
          : flags('images/flag.png');
      await repo.getCountries();
      expect(repo.previewFor('8'), isNull);
      final detail = CitizenshipCountryDetailsBloc(citizenshipRepository: repo);
      addTearDown(detail.close);
      final response = Completer<ResponseBody>();
      adapter.handler = (_) => response.future;
      detail.add(const CitizenshipCountryDetailsFetchRequested(countryId: '7'));
      final loading =
          await detail.stream.first as CitizenshipCountryDetailsLoading;
      expect(loading.preview!.image.queryParameters['file'], 'images/flag.png');
      expect(loading.data, isNull);
      response.complete(flags('images/new.png'));
      final updated = await detail.stream.first;
      expect(
        updated.data!.country.image.queryParameters['file'],
        'images/new.png',
      );
    },
  );
}
