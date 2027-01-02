import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/utils/network/pending_reads.dart';
import 'package:one11_group/core/presentation/widgets/based_custom_network_image_widget.dart';
import 'package:one11_group/core/presentation/widgets/image_feed.dart';
import 'package:one11_group/features/home/presentation/blocs/home_search/home_search_bloc.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import 'package:one11_group/features/services/data/repositories/services_repository_impl.dart';
import 'package:one11_group/features/services/presentation/blocs/services/services_bloc.dart';

import '../integration_test/fixtures/home_backend_fixture.dart';

void main() {
  test('independent keys and failures do not prevent a later retry', () async {
    final reads = PendingReads<int, String>();
    final first = reads.run(1, () async => throw const FormatException());
    expect(reads.run(1, () async => 'unexpected'), same(first));
    final other = reads.run(2, () async => 'other');
    await expectLater(first, throwsFormatException);
    expect(await other, 'other');
    expect(await reads.run(1, () async => 'new'), 'new');
  });

  test(
    'Home cancels an obsolete HTTP search before debounce and on close',
    () async {
      final fixture = HomeBackendFixture();
      addTearDown(fixture.close);
      final pending = Completer<ResponseBody>();
      final requestsStarted = [Completer<void>(), Completer<void>()];
      fixture.adapter.handler = (_) {
        requestsStarted[fixture.adapter.requests.length - 1].complete();
        return pending.future;
      };
      final bloc = HomeSearchBloc(repository: fixture.repository);
      void submit(String query) => bloc
        ..add(HomeSearchQueryChanged(query))
        ..add(HomeSearchSubmitted());
      submit('visa');
      await requestsStarted.first.future;
      final token = fixture.adapter.requests.single.cancelToken!;
      expect(token.isCancelled, isFalse);
      bloc.add(HomeSearchQueryChanged('passport'));
      await Future<void>.delayed(Duration.zero);
      expect(token.isCancelled, isTrue);
      expect(fixture.adapter.requests, hasLength(1));
      submit('passport');
      await requestsStarted.last.future;
      expect(fixture.adapter.requests, hasLength(2));
      await bloc.close();
      expect(fixture.adapter.requests.last.cancelToken!.isCancelled, isTrue);
      pending.complete(ResponseBody.fromString('{}', 200));
    },
  );

  test(
    'a filter change cancels both catalogue and category HTTP calls',
    () async {
      final fixture = HomeBackendFixture();
      addTearDown(fixture.close);
      final pending = Completer<ResponseBody>();
      final requestsStarted = [Completer<void>(), Completer<void>()];
      fixture.adapter.handler = (_) {
        requestsStarted[fixture.adapter.requests.length - 1].complete();
        return pending.future;
      };
      final bloc = ServicesBloc(
        servicesRepository: ServicesRepositoryImpl(
          ServicesRemoteDataSource(fixture.dio, fixture.configuration),
          fixture.configuration,
          fixture.auth,
        ),
      );
      bloc.add(ServicesRequested());
      await requestsStarted.last.future;
      final requests = fixture.adapter.requests;
      expect(requests, hasLength(2));
      expect(requests.first.cancelToken, same(requests.last.cancelToken));
      bloc.add(ServicesQueryChanged('new query'));
      await Future<void>.delayed(Duration.zero);
      expect(requests.first.cancelToken!.isCancelled, isTrue);
      expect(bloc.state, isA<ServicesLoading>());
      await bloc.close();
      pending.complete(ResponseBody.fromString('{}', 200));
    },
  );

  Widget feed(
    ValueNotifier<bool> allowed,
    ScrollController scroll,
    Future<void> Function(String) load,
  ) => MaterialApp(
    home: Center(
      child: SizedBox(
        height: 195,
        child: CustomScrollView(
          controller: scroll,
          scrollCacheExtent: const ScrollCacheExtent.pixels(0),
          slivers: [
            ImageFeed(
              prefetchAllowed: allowed,
              loadImage: load,
              itemCount: 20,
              itemBuilder: (_, index) =>
                  SizedBox(height: 100, child: Text('row $index')),
              imagesForRow: (index) => [
                null,
                Uri.parse('asset:/local'),
                Uri.https('example.org', '/$index'),
                Uri.https('example.org', '/$index'),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets(
    'visible rows come first and only two upcoming files warm on unmetered networks',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final allowed = ValueNotifier(false);
      final scroll = ScrollController();
      final loads = <String>[];
      await tester.pumpWidget(
        feed(allowed, scroll, (url) async => loads.add(url)),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('row 1'), findsOneWidget);
      expect(find.text('row 2'), findsNothing);
      expect(loads, isEmpty);
      allowed.value = true;
      await tester.pump(const Duration(milliseconds: 100));
      expect(loads, isEmpty);
      await tester.pump(const Duration(milliseconds: 100));
      expect(loads, ['https://example.org/2', 'https://example.org/3']);
      scroll.jumpTo(300);
      await tester.pump();
      scroll.jumpTo(600);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(loads.skip(2), ['https://example.org/8', 'https://example.org/9']);
      scroll.jumpTo(400);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(loads.skip(4), ['https://example.org/3', 'https://example.org/2']);
      scroll.jumpTo(900);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 1));
      expect(loads, hasLength(6));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
      scroll.dispose();
      allowed.dispose();
    },
  );

  testWidgets('changing connection during a transfer drops the queued file', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final allowed = ValueNotifier(true);
    final scroll = ScrollController();
    final loads = <String>[];
    final pending = Completer<void>();
    await tester.pumpWidget(
      feed(allowed, scroll, (url) {
        loads.add(url);
        return pending.future;
      }),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(loads, hasLength(1));
    allowed.value = false;
    pending.complete();
    await tester.pump(const Duration(seconds: 1));
    expect(loads, hasLength(1));
    await tester.pumpWidget(const SizedBox());
    scroll.dispose();
    allowed.dispose();
  });

  testWidgets('large hero images use a bounded decoder', (tester) async {
    const url = 'https://example.invalid/hero';
    final key = await const ResizeImage(
      CachedNetworkImageProvider(url, cacheKey: url),
      width: 2048,
    ).obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(Completer<ImageInfo>().future),
    );
    addTearDown(() => imageCache.evict(key));
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(devicePixelRatio: 4),
          child: BaseNetworkImage(url: url),
        ),
      ),
    );
    final widget = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(widget.memCacheWidth, 2048);
  });
}
