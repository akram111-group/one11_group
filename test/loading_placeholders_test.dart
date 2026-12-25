import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/presentation/widgets/base_shimmer_widget.dart';
import 'package:one11_group/core/presentation/widgets/custom_spin_kit_pulse.dart';
import 'package:one11_group/features/news/domain/entities/news_catalogue.dart';
import 'package:one11_group/features/news/presentation/widgets/news_article_card.dart';
import 'package:one11_group/gen/localizations_generated/l10n.dart';
import 'package:shimmer/shimmer.dart';

void main() {
  for (final fails in [false, true]) {
    testWidgets(
      'image holds its size while loading and stops pulsing on ${fails ? "error" : "success"}',
      (tester) async {
        final uri = Uri.https('example.invalid', '/photo-$fails');
        final frame = Completer<ImageInfo>();
        final provider = NetworkImage(uri.toString());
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
