import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:one11_group/features/welcome/presentation/widgets/welcome_branding.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Real bundled fonts make layout checks representative of the app.
    final poppins = FontLoader('Poppins');
    for (final weight in ['Light', 'Regular', 'SemiBold', 'Bold']) {
      poppins.addFont(
        rootBundle.load('assets/fonts/Poppins/Poppins-$weight.ttf'),
      );
    }
    await poppins.load();
    final nunito = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito/Nunito-Regular.ttf'));
    await nunito.load();
  });

  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(852, 393),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('welcome fits $size ${language.code} textScale=$textScale', (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({});
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(() async {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
            await resetInjection();
          });
          await configureInjection('dev');
          await getIt<AppSettings>().setLanguage(language);
          final previewKey = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(key: previewKey, child: const App()),
          );
          await tester.pumpAndSettle();

          final context = tester.element(find.byType(WelcomeScreen));
          final photos = Assets.images.welcome;
          await tester.runAsync(() async {
            await Future.wait(
              [
                photos.residencyPng,
                photos.realEstatePng,
                photos.citizenshipPng,
                photos.advisoryPng,
                photos.visasPng,
                photos.attestationPng,
                photos.logo,
              ].map((asset) => precacheImage(asset.provider(), context)),
            );
          });
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(getIt<AppRouter>().current.name, WelcomeRoute.name);
          expect(find.byType(Image), findsNWidgets(7));
          expect(find.byType(IconButton), findsNothing);
          expect(
            Directionality.of(context),
            language == LanguageEnum.arabic
                ? TextDirection.rtl
                : TextDirection.ltr,
          );

          final branding = find.byType(WelcomeBranding);
          await tester.ensureVisible(branding);
          await tester.pumpAndSettle();
          final rect = tester.getRect(branding);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width));
          expect(tester.takeException(), isNull);

          if (const bool.fromEnvironment('SAVE_WELCOME_PREVIEWS') &&
              textScale == 1 &&
              language == LanguageEnum.english) {
            // Reset scrolling to capture the initial state, including photos.
            final scroll = tester.state<ScrollableState>(
              find.byType(Scrollable).first,
            );
            scroll.position.jumpTo(0);
            await tester.pumpAndSettle();
            final boundary =
                previewKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final output = File(
              'tmp/welcome-review/${size.width.toInt()}x${size.height.toInt()}.png',
            );
            await tester.runAsync(() async {
              final capture = await boundary.toImage();
              final bytes = await capture.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await output.parent.create(recursive: true);
              await output.writeAsBytes(bytes!.buffer.asUint8List());
              capture.dispose();
            });
          }
        });
      }
    }
  }
}
