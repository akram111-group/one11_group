import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/presentation/widgets/base_shimmer_widget.dart';
import 'package:one11_group/core/presentation/widgets/thumbnail_image.dart';
import 'package:one11_group/core/presentation/widgets/custom_spin_kit_pulse.dart';
import 'package:one11_group/features/news/domain/entities/news_catalogue.dart';
import 'package:one11_group/features/news/presentation/news_cover.dart';
import 'package:one11_group/features/news/presentation/widgets/news_article_card.dart';
import 'package:one11_group/gen/localizations_generated/l10n.dart';
import 'package:shimmer/shimmer.dart';

void main() {
  testWidgets(
    'thumbnail sizes account for display density without distorting images',
    (tester) async {
      const source = NetworkImage('https://example.invalid/photo');
      late ResizeImage tile;
      late ResizeImage avatar;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(devicePixelRatio: 3),
          child: Builder(
            builder: (context) {
              tile = thumbnailImage(context, source, width: 78, height: 72);
              avatar = thumbnailImage(
                context,
                source,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect((tile.width, tile.height), (234, 216));
      expect((avatar.width, avatar.height), (336, 336));
      expect(tile.policy, ResizeImagePolicy.fit);
      expect(tile.allowUpscaling, isFalse);
    },
  );

  for (final fails in [false, true]) {
    testWidgets(
      'image holds its size while loading and stops pulsing on ${fails ? "error" : "success"}',
      (tester) async {
        final uri = Uri.https('example.invalid', '/photo-$fails');
        final frame = Completer<ImageInfo>();
        final pixels = (84 * tester.view.devicePixelRatio).ceil();
        final provider = await ResizeImage(
          CachedNetworkImageProvider(uri.toString(), cacheKey: uri.toString()),
          width: pixels,
        ).obtainKey(ImageConfiguration.empty);
        imageCache.putIfAbsent(
          provider,
          () => OneFrameImageStreamCompleter(frame.future),
        );
        addTearDown(() => imageCache.evict(provider));
        final article = NewsArticle(
          id: 'article',
          publishedAt: DateTime.utc(2026),
          title: 'News',
          arabicTitle: 'أخبار',
          image: uri,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox.square(
                dimension: 84,
                child: NewsArticleImage(article: article),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final cached = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(cached.cacheKey, uri.toString());
        expect(cached.memCacheWidth, pixels);
        expect(cached.fadeInDuration, Duration.zero);
        expect(cached.fadeOutDuration, Duration.zero);
        expect(find.byType(SpinKitPulse), findsOneWidget);
        final tile = find.byType(NewsArticleImage);
        final before = tester.getRect(tile);
        if (fails) {
          frame.completeError(Exception('image unavailable'));
        } else {
          final image = await tester.runAsync(
            () => createTestImage(width: 24, height: 24),
          );
          frame.complete(ImageInfo(image: image!));
        }
        await tester.pumpAndSettle();
        expect(find.byType(CustomSpinKitPulse), findsNothing);
        expect(
          find.byIcon(Icons.image_outlined),
          fails ? findsOneWidget : findsNothing,
        );
        expect(tester.getRect(tile), before);
        if (!fails) {
          expect(
            tester.widget<RawImage>(find.byType(RawImage)).image,
            isNotNull,
          );
        }
      },
    );
  }

  for (final media in [
    const MediaQueryData(size: Size(360, 800), devicePixelRatio: 2.625),
    const MediaQueryData(size: Size(393, 852), devicePixelRatio: 3),
    const MediaQueryData(
      size: Size(844, 390),
      devicePixelRatio: 2,
      padding: EdgeInsets.symmetric(horizontal: 44),
    ),
    const MediaQueryData(
      size: Size(430, 800),
      devicePixelRatio: 2,
      padding: EdgeInsets.only(left: 22),
    ),
  ]) {
    testWidgets('News reuses the predecoded cover at ${media.size}', (
      tester,
    ) async {
      final uri = Uri.https('example.invalid', '/preload-${media.size.width}');
      final key = await NewsCover.provider(
        uri.toString(),
        media,
      ).obtainKey(ImageConfiguration.empty);
      final frame = Completer<ImageInfo>();
      imageCache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(frame.future),
      );
      addTearDown(() => imageCache.evict(key));
      final ready = ValueNotifier(false);
      late BuildContext root;
      await tester.pumpWidget(
        MediaQuery(
          data: media,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                root = context;
                return Center(
                  child: SizedBox(
                    width: media.size.width,
                    child: SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: NewsCover.maxWidth,
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: NewsCover.inset(media.size.width),
                            ),
                            child: ValueListenableBuilder(
                              valueListenable: ready,
                              builder: (_, show, _) => show
                                  ? AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: NewsArticleImage(
                                        article: NewsArticle(
                                          id: '1',
                                          publishedAt: DateTime.utc(2026),
                                          title: 'News',
                                          arabicTitle: 'أخبار',
                                          image: uri,
                                          featured: true,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      final preload = NewsCover.preload(root, uri.toString());
      final image = await tester.runAsync(
        () => createTestImage(width: 48, height: 24),
      );
      frame.complete(ImageInfo(image: image!));
      await tester.pump();
      await preload;
      expect(imageCache.statusForKey(key).keepAlive, isTrue);
      ready.value = true;
      await tester.pump();
      expect(find.byType(CustomSpinKitPulse), findsNothing);
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
      await tester.pumpWidget(const SizedBox());
      ready.dispose();
    });
  }

  testWidgets(
    'one loading label, RTL shimmer and static reduced-motion placeholders',
    (tester) async {
      Widget sample(bool reduce) => MaterialApp(
        theme: ThemeData.dark(),
        localizationsDelegates: const [AppLocalizations.delegate],
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                SizedBox(width: 225, child: ListSkeleton(thumbnail: true)),
                SizedBox.square(dimension: 72, child: CustomSpinKitPulse()),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(sample(false));
      expect(find.bySemanticsLabel('Loading content'), findsOneWidget);
      expect(
        tester.widget<Shimmer>(find.byType(Shimmer)).direction,
        ShimmerDirection.rtl,
      );
      await tester.pumpWidget(sample(true));
      await tester.pumpAndSettle();
      expect(find.byType(Shimmer), findsNothing);
      expect(find.byType(SpinKitPulse), findsNothing);
      expect(find.byType(SkeletonBlock), findsWidgets);
      expect(find.bySemanticsLabel('Loading content'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
