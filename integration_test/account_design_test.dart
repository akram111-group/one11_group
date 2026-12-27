import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/presentation/widgets/account_content.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final platform = Platform.isAndroid ? 'android' : 'ios';
  testWidgets(
    'Account native profile, settings, tab state and safe-area layout',
    (tester) async {
      final session = await startFixtureApp();
      await session.signIn();
      final fixture = await AccountDesignFixture.install();
      await tester.pumpAndSettle();
      final settings = getIt<SettingsBloc>();
      final language = settings.language;
      final theme = settings.themeMode;
      addTearDown(() async {
        settings.add(SettingsLanguageChanged(language));
        await settings.stream.first;
        settings.add(SettingsThemeChanged(theme));
        await settings.stream.first;
      });
      settings.add(SettingsLanguageChanged(LanguageEnum.english));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.light));
      await settings.stream.first;
      unawaited(
        getIt<AppRouter>().push(const HomeRoute(children: [AccountRoute()])),
      );
      await tester.pumpAndSettle();
      if (Platform.isAndroid) {
        await binding.convertFlutterSurfaceToImage();
        await tester.pumpAndSettle();
      }
      expect(find.text('Angel Test'), findsOneWidget);
      expect(find.text('Verified with UAE PASS'), findsOneWidget);
      expect(
        tester
            .widget<HomeBottomNavigation>(find.byType(HomeBottomNavigation))
            .selected
            .name,
        'account',
      );
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('account-$platform-en');
      final security = find.byKey(const ValueKey('account-row-safetyBoxPin'));
      await Scrollable.ensureVisible(tester.element(security), alignment: 0.4);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('account-$platform-security');
      await tester.tap(find.byKey(const ValueKey('account-row-biometric')));
      await tester.pumpAndSettle();
      expect(fixture.overview.biometricSignInEnabled, isFalse);
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(AccountContent),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const ValueKey('account-version'))).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byType(HomeBottomNavigation)).top,
        ),
      );
      await binding.takeScreenshot('account-$platform-bottom');
      final offset = scroll.position.pixels;
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-nav-account')));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, offset);
      expect(fixture.loads, 1);
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(AccountContent))),
        TextDirection.rtl,
      );
      await binding.takeScreenshot('account-$platform-ar-dark');
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('account-$platform-ar-dark-bottom');
      expect(tester.takeException(), isNull);
    },
  );
}
