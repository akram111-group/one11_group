import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/features/home/presentation/blocs/home/home_bloc.dart';
import 'package:one11_group/features/home/presentation/quick_access_startup.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import 'package:one11_group/features/services/data/repositories/services_repository_impl.dart';
import 'package:one11_group/features/services/presentation/blocs/services/services_bloc.dart';
import 'package:one11_group/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../integration_test/fixtures/home_backend_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HomeBackendFixture fixture;
  late ServicesRepositoryImpl repository;
  late List<Map<String, dynamic>> cards;
  HomeBloc home() => HomeBloc(homeRepository: fixture.repository);
  ServicesBloc catalogue() => ServicesBloc(servicesRepository: repository);
  Future<void> load(HomeBloc bloc) async {
    bloc.add(HomeRequested());
    await bloc.stream.firstWhere((state) => state is HomeSuccessful);
  }

  Future<void> browse(ServicesBloc bloc) async {
    bloc.add(ServicesRequested());
    await bloc.stream.firstWhere((state) => state is ServicesSuccessful);
  }

  setUp(() async {
    HydratedBloc.storage = MemoryBlocStorage();
    FlutterSecureStorage.setMockInitialValues({});
    fixture = HomeBackendFixture();
    await fixture.auth.restore();
    repository = ServicesRepositoryImpl(
      ServicesRemoteDataSource(fixture.dio, fixture.configuration),
      fixture.configuration,
      fixture.auth,
    );
    cards = [
      for (final card in HomeFixtureAdapter.cards)
        {
          ...card,
          'mobile_image': 'images/mobile-services/${card['id']}.webp',
          'category_id': 1,
        },
    ];
    fixture.adapter.handler = (r) async => HomeFixtureAdapter.json(
      r.path == 'services/category'
          ? {
              'categories': [
                {'id': 1, 'en_name': 'Services', 'ar_name': 'الخدمات'},
              ],
            }
          : {'services': cards},
    );
  });
  tearDown(() async {
    fixture.close();
    await HydratedBloc.storage.close();
    HydratedBloc.storage = null;
  });

  testWidgets(
    'Welcome starts one request and Home shows last results while it is pending',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await configureInjection('dev');
      addTearDown(resetInjection);
      await fixture.install();
      cards = HomeFixtureAdapter.cards;
      await HydratedBloc.storage.write(
        'home.public.v1.${fixture.configuration.baseUrl}',
        {'saved': DateTime.now().millisecondsSinceEpoch, 'services': cards},
      );
      final response = Completer<ResponseBody>();
      fixture.adapter.handler = (_) => response.future;
      await tester.pumpWidget(
        RepositoryProvider<QuickAccessStartup>(
          lazy: false,
          create: (_) => QuickAccessStartup(getIt<AuthBloc>(), home),
          dispose: (startup) => startup.dispose(),
          child: const App(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(fixture.adapter.requests, hasLength(1));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      final firstCard = find.byKey(const ValueKey('home-service-citizenship'));
      expect(firstCard, findsOneWidget);
      expect(find.byKey(const ValueKey('home-quick-loading')), findsNothing);
      expect(fixture.adapter.requests, hasLength(1));
      response.complete(
        HomeFixtureAdapter.json({
          'services': [cards.last],
        }),
      );
      await tester.pumpAndSettle();
      expect(firstCard, findsNothing);
      expect(find.byKey(const ValueKey('home-service-visa')), findsOneWidget);
    },
  );

  test(
    'restored Quick Access remains visible until the background response replaces it',
    () async {
      final first = home();
      await load(first);
      await first.close();
      final restored = home();
      addTearDown(restored.close);
      expect(restored.state.data!.services, hasLength(4));
      expect(
        restored.state.data!.services.first.image!.queryParameters['file'],
        'images/mobile-services/3.webp',
      );
      final response = Completer<ResponseBody>();
      fixture.adapter.handler = (_) => response.future;
      restored.add(HomeRequested());
      await restored.stream.firstWhere((s) => s is HomeLoading);
      expect(restored.state.data!.services, hasLength(4));
      response.complete(
        HomeFixtureAdapter.json({
          'services': [cards.last],
        }),
      );
      await restored.stream.firstWhere((s) => s is HomeSuccessful);
      expect(restored.state.data!.services.single.slug, 'visa-application');
    },
  );

  test(
    'only the default catalogue is saved and a failed refresh keeps its labels',
    () async {
      final first = catalogue();
      await browse(first);
      cards = [cards.first];
      first.add(ServicesCategorySelected(first.state.data!.categories.single));
      await first.stream.firstWhere((s) => s is ServicesSuccessful);
      expect(first.state.data!.services, hasLength(1));
      await first.close();
      final restored = catalogue();
      addTearDown(restored.close);
      expect(restored.state.data!.services, hasLength(4));
      expect(restored.categories.single.arabic, 'الخدمات');
      fixture.adapter.handler = (_) async =>
          HomeFixtureAdapter.json({}, status: 503);
      restored.add(ServicesRequested());
      await restored.stream.firstWhere((s) => s is ServicesFailure);
      expect(restored.state.data!.services.first.category.id, '1');
    },
  );

  test('signed-in lists do not restore or overwrite anonymous lists', () async {
    final guest = home();
    final all = catalogue();
    await load(guest);
    await browse(all);
    await guest.close();
    await all.close();
    await fixture.auth.signIn(const SessionTokens(accessToken: 'private'));
    final signed = home();
    final privateList = catalogue();
    expect(signed.state.data, isNull);
    expect(privateList.state.data, isNull);
    cards = [
      {...cards.first, 'en_name': 'Private assignment'},
    ];
    await load(signed);
    await browse(privateList);
    await signed.close();
    await privateList.close();
    await fixture.auth.signOut();
    final again = home();
    final againList = catalogue();
    addTearDown(again.close);
    addTearDown(againList.close);
    expect(again.state.data!.services, hasLength(4));
    expect(againList.state.data!.services, hasLength(4));
  });

  test(
    'signed URLs and authorization headers never enter public snapshots',
    () async {
      cards.first['mobile_image'] =
          'https://example.invalid/signed?secret=private';
      final guest = home();
      await load(guest);
      await guest.close();
      fixture.dio.options.headers['Authorization'] = 'Bearer test';
      cards = [cards.last];
      final another = home();
      expect(another.state.data!.services.first.image, isNull);
      await load(another);
      await another.close();
      final restored = home();
      addTearDown(restored.close);
      expect(restored.state.data!.services, hasLength(4));
    },
  );

  test('expired or corrupt snapshots fall back to the network', () async {
    final first = home();
    await load(first);
    final key = first.storageToken;
    await first.close();
    final old = Map<String, dynamic>.from(
      HydratedBloc.storage.read(key) as Map,
    );
    old['saved'] = DateTime.now()
        .subtract(const Duration(days: 2))
        .millisecondsSinceEpoch;
    await HydratedBloc.storage.write(key, old);
    final expired = home();
    expect(expired.state.data, isNull);
    await expired.close();
    await HydratedBloc.storage.write(key, {
      'saved': DateTime.now().millisecondsSinceEpoch,
      'services': [42],
    });
    final corrupt = home();
    expect(corrupt.state.data, isNull);
    await load(corrupt);
    expect(corrupt.state.data!.services, hasLength(4));
    await corrupt.close();
  });

  test(
    'startup schedules each unique image once and hands the same request to Home',
    () async {
      final first = home();
      await load(first);
      await first.close();
      fixture.adapter.requests.clear();
      final urls = <String>[];
      final startup = QuickAccessStartup(
        fixture.auth,
        home,
        loadImage: (url) async {
          urls.add(url);
          throw Exception('temporary failure');
        },
      );
      addTearDown(startup.dispose);
      expect(urls, hasLength(4));
      await pumpEventQueue();
      final transferred = startup.take();
      addTearDown(transferred.close);
      expect(transferred.state, isA<HomeSuccessful>());
      expect(transferred.requestStarted, isTrue);
      expect(urls, hasLength(4));
      expect(fixture.adapter.requests, hasLength(1));
    },
  );

  test(
    'Quick Access retries deferred images once without repeating the Home read',
    () async {
      final allowed = ValueNotifier(false);
      final warmed = <String>[];
      final startup = QuickAccessStartup(
        fixture.auth,
        home,
        prefetchAllowed: allowed,
        loadImage: (url) async => warmed.add(url),
      );
      addTearDown(startup.dispose);
      await pumpEventQueue();
      expect(fixture.adapter.requests, hasLength(1));
      expect(warmed, isEmpty);
      allowed.value = true;
      expect(warmed.toSet(), hasLength(4));
      allowed.value = false;
      allowed.value = true;
      expect(warmed, hasLength(4));
      expect(fixture.adapter.requests, hasLength(1));
      await startup.take().close();
    },
  );

  test(
    'a late response from before sign-in cannot preload another session',
    () async {
      final late = Completer<ResponseBody>();
      fixture.adapter.handler = (_) => late.future;
      final urls = <String>[];
      final startup = QuickAccessStartup(
        fixture.auth,
        home,
        loadImage: (url) async => urls.add(url),
      );
      addTearDown(startup.dispose);
      await pumpEventQueue();
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'services': [cards.last],
      });
      await fixture.auth.signIn(
        const SessionTokens(accessToken: 'new session'),
      );
      await pumpEventQueue();
      late.complete(HomeFixtureAdapter.json({'services': cards}));
      await pumpEventQueue();
      final current = startup.take();
      addTearDown(current.close);
      expect(current.state.data!.services.single.slug, 'visa-application');
      expect(urls, hasLength(1));
    },
  );
}
