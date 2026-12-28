import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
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

  Future<void> launch(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await configureInjection('dev');
    addTearDown(resetInjection);
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
  }

  testWidgets('tapping Welcome opens Sign in and pauses the guest timer', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.byType(WelcomeBranding));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, WelcomeRoute.name);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, HomeRoute.name);
  });

  testWidgets(
    'introduction opens Home automatically without keeping Welcome in Back history',
    (tester) async {
      await launch(tester);
      expect(getIt<AppRouter>().current.name, WelcomeRoute.name);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
      expect(
        getIt<AppRouter>().stack.where(
          (route) => route.name == WelcomeRoute.name,
        ),
        isEmpty,
      );
    },
  );

  testWidgets(
    'introduction never replaces another screen and restarts when returning',
    (tester) async {
      await launch(tester);
      getIt<AppRouter>().push(SignInRoute());
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      await getIt<AppRouter>().maybePop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
    },
  );

  testWidgets(
    'backgrounding pauses the introduction until the app is resumed',
    (tester) async {
      await launch(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 4));
      expect(getIt<AppRouter>().current.name, WelcomeRoute.name);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(852, 393),
    const Size(768, 1024),
    const Size(280, 653),
    const Size(568, 320),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final textScale in [1.0, 2.0, 3.0]) {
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
          getIt<SettingsBloc>().add(SettingsLanguageChanged(language));
          await getIt<SettingsBloc>().stream.first;
          final previewKey = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(key: previewKey, child: const App()),
          );
          await tester.pumpAndSettle();

          final context = tester.element(find.byType(WelcomeScreen));
          final photos = Assets.icons.png.welcome;
          await tester.runAsync(() async {
            await Future.wait(
              [
                photos.residency,
                photos.realEstate,
                photos.citizenship,
                photos.advisory,
                photos.visas,
                photos.attestation,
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
