import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/features/news/presentation/widgets/news_article_card.dart';
import 'package:one11_group/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('public News renders a decoded image on first visit and reopen', (
    tester,
  ) async {
    await app.main();
    Future<void> waitFor(Finder finder) async {
      final watch = Stopwatch()..start();
      while (finder.evaluate().isEmpty &&
          watch.elapsed < const Duration(seconds: 35)) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(finder, findsWidgets);
    }

    final shortcut = find.byKey(const ValueKey('home-shortcut-news'));
    final cards = find.byType(NewsArticleCard);
    final photo = find.descendant(
      of: find.byType(NewsArticleImage).first,
      matching: find.byWidgetPredicate(
        (widget) => widget is RawImage && widget.image != null,
      ),
    );
    for (var visit = 1; visit <= 2; visit++) {
      await waitFor(shortcut);
      await tester.ensureVisible(shortcut);
      await tester.pump(const Duration(milliseconds: 450));
      final watch = Stopwatch()..start();
      await tester.tap(shortcut);
      await waitFor(cards);
      final cardTime = watch.elapsedMilliseconds;
      await waitFor(photo);
      debugPrint(
        'Public News visit $visit: cards ${cardTime}ms, decoded image ${watch.elapsedMilliseconds}ms',
      );
      if (visit == 1) {
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.byKey(const ValueKey('news-back')));
        await tester.pump(const Duration(milliseconds: 600));
        expect(cards, findsNothing);
      }
    }
  }, skip: !const bool.fromEnvironment('CHECK_PUBLIC_NEWS'));
}
