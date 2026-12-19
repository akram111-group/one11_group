import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/welcome/presentation/widgets/welcome_branding.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);

  final screens =
      <({String name, PageRouteInfo Function() route, Finder last})>[
        (
          name: 'welcome',
          route: () => const WelcomeRoute(),
          last: find.byType(WelcomeBranding),
        ),
        (
          name: 'sign-in',
          route: () => SignInRoute(),
          last: find.byKey(const ValueKey('sign-in-submit')),
        ),
        (
          name: 'signup',
          route: () => CreateAccountRoute(),
          last: find.byKey(const ValueKey('create-account-submit')),
        ),
        (
          name: 'UAE PASS',
          route: () => UaePassSignUpRoute(),
          last: find.byKey(const ValueKey('uae-pass-register')),
        ),
      ];
  final situations = [
    (
      name: 'small phone, large text, keyboard',
      size: const Size(320, 568),
      language: LanguageEnum.english,
      scale: 2.0,
      padding: const FakeViewPadding(top: 44, bottom: 34),
      keyboard: 280.0,
    ),
    (
      name: 'Arabic phone with notch and keyboard',
      size: const Size(375, 667),
      language: LanguageEnum.arabic,
      scale: 1.3,
      padding: const FakeViewPadding(top: 59, bottom: 34),
      keyboard: 260.0,
    ),
    (
      name: 'Arabic landscape with side insets',
      size: const Size(844, 390),
      language: LanguageEnum.arabic,
      scale: 2.0,
      padding: const FakeViewPadding(left: 59, right: 59, bottom: 21),
      keyboard: 0.0,
    ),
  ];
  for (final screen in screens) {
    for (final situation in situations) {
      testWidgets('${screen.name}: ${situation.name}', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = situation.size;
        tester.view.viewPadding = situation.padding;
        tester.view.padding = situation.padding;
        tester.platformDispatcher.textScaleFactorTestValue = situation.scale;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewPadding();
          tester.view.resetPadding();
          tester.view.resetViewInsets();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        await pumpAuthApp(
          tester,
          route: screen.route(),
          language: situation.language,
          theme: ThemeMode.dark,
        );
        final keyboard = screen.name == 'welcome' ? 0.0 : situation.keyboard;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        tester.view.padding = FakeViewPadding(
          top: situation.padding.top,
          left: situation.padding.left,
          right: situation.padding.right,
          bottom: keyboard == 0 ? situation.padding.bottom : 0,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(screen.last);
        await tester.pumpAndSettle();
        final rect = tester.getRect(screen.last);
        expect(rect.left, greaterThanOrEqualTo(situation.padding.left));
        expect(
          rect.right,
          lessThanOrEqualTo(situation.size.width - situation.padding.right),
        );
        if (screen.name != 'welcome') {
          expect(rect.top, greaterThanOrEqualTo(situation.padding.top));
          expect(
            rect.bottom,
            lessThanOrEqualTo(
              situation.size.height -
                  (keyboard == 0 ? situation.padding.bottom : keyboard),
            ),
          );
          expect(rect.height, greaterThanOrEqualTo(44));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
