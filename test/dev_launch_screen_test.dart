import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/src/dev_launch_screen.dart';

// Unflavored flutter test runs omit assets restricted to the dev flavor.
class _LaunchAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == DevLaunchScreen.wordmark) {
      return ByteData.sublistView(File(key).readAsBytesSync());
    }
    return rootBundle.load(key);
  }
}

void main() {
  test('Android launch uses the complete iOS wordmark', () {
    final original = File(
      'ios/Runner/Assets.xcassets/LaunchWordmarkDev.imageset/LaunchWordmark.png',
    );
    expect(
      File(DevLaunchScreen.wordmark).readAsBytesSync(),
      original.readAsBytesSync(),
    );
  });

  testWidgets(
    'logo fits uncropped and app is mounted once beneath launch screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final ready = Completer<Widget>();
      tester.view.physicalSize = const Size(589, 1280);
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _LaunchAssets(),
          child: DevLaunchScreen(ready: ready.future),
        ),
      );
      final logo = find.byType(Image);
      expect(tester.widget<Image>(logo).fit, BoxFit.contain);
      expect(
        tester.widget<ColoredBox>(find.byType(ColoredBox)).color,
        DevLaunchScreen.gold,
      );
      final rect = tester.getRect(logo);
      expect(rect.center.dx, closeTo(294.5, 0.1));
      expect(rect.center.dy, closeTo(644, 1));
      expect(rect.width, closeTo(400, 1));
      expect(rect.height, closeTo(100, 1));
      tester.view.physicalSize = const Size(1080, 2400);
      await tester.pump();
      expect(tester.getSize(logo).width, closeTo(734.4, 0.1));
      expect(tester.getSize(logo).aspectRatio, closeTo(926 / 232, 0.001));
      await tester.runAsync(
        () => precacheImage(
          tester.widget<Image>(logo).image,
          tester.element(logo),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      ready.complete(const Placeholder());
      await tester.pumpAndSettle();
      expect(logo, findsOneWidget);
      final first = tester.element(find.byType(Placeholder));
      await tester.pump(const Duration(milliseconds: 1450));
      expect(logo, findsNothing);
      expect(tester.element(find.byType(Placeholder)), same(first));
    },
  );
}
