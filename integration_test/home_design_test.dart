import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/home/presentation/screens/home_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final platform = Platform.isAndroid ? 'android' : 'ios';
  testWidgets(
    'Home native layout, search, settings, navigation and community',
    (tester) async {
      await application.main();
      await tester.pumpAndSettle();
      final settings = getIt<SettingsBloc>();
      final originalLanguage = settings.language;
      final originalTheme = settings.themeMode;
      addTearDown(() async {
        settings.add(SettingsLanguageChanged(originalLanguage));
        await settings.stream.first;
        settings.add(SettingsThemeChanged(originalTheme));
        await settings.stream.first;
      });
      settings.add(SettingsLanguageChanged(LanguageEnum.english));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.light));
      await settings.stream.first;
      final router = getIt<AppRouter>();
      unawaited(router.push(const HomeRoute()));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (Platform.isAndroid) {
        await binding.convertFlutterSurfaceToImage();
        await tester.pumpAndSettle();
      }
      await binding.takeScreenshot('home-$platform-en');
      final initialPillHeight = tester
          .getSize(find.byKey(const ValueKey('home-navigation-bar')))
          .height;
      for (final tab in [
        'applications',
        'services',
        'appointments',
        'account',
        'home',
      ]) {
        await tester.tap(find.byKey(ValueKey('home-nav-$tab')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final bar = find.byKey(const ValueKey('home-navigation-bar'));
        final media = MediaQuery.of(tester.element(find.byType(HomeScreen)));
        expect(tester.getSize(bar).height, closeTo(initialPillHeight, .1));
        expect(
          tester.getRect(bar).bottom,
          lessThan(media.size.height - media.viewPadding.bottom),
        );
        if (Platform.isAndroid) {
          expect(
            SystemChrome.latestStyle!.systemNavigationBarIconBrightness,
            Brightness.dark,
          );
        }
        expect(
          SystemChrome.latestStyle!.statusBarIconBrightness,
          tab == 'home' ? Brightness.light : Brightness.dark,
        );
        expect(
          SystemChrome.latestStyle!.statusBarBrightness,
          tab == 'home' ? Brightness.dark : Brightness.light,
        );
        await binding.takeScreenshot('navigation-$platform-$tab-en');
      }
      await tester.tap(find.byKey(const ValueKey('home-view-services')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('services-screen')), findsOneWidget);
      await binding.takeScreenshot('home-$platform-services-empty');
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Quick access'));
      await tester.pumpAndSettle();
      await binding.takeScreenshot('home-$platform-quick-access');
      var scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final nearby = find.byKey(const ValueKey('home-nearby'));
      final nav = find.byKey(const ValueKey('home-nav-services'));
      expect(tester.getRect(nearby).bottom, lessThan(tester.getRect(nav).top));
      await binding.takeScreenshot('home-$platform-community');
      await tester.tap(find.byKey(const ValueKey('home-dismiss-community')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-community-card')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      final search = find.descendant(
        of: find.byKey(const ValueKey('home-search')),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(search);
      await tester.pumpAndSettle();
      await tester.tap(search);
      await tester.enterText(search, 'attestation');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home-service-attestation')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('home-service-citizenship')),
        findsNothing,
      );
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-theme')));
      await tester.pumpAndSettle();
      expect(settings.themeMode, ThemeMode.dark);
      await tester.tap(find.byKey(const ValueKey('home-language')));
      await tester.pumpAndSettle();
      expect(settings.language, LanguageEnum.arabic);
      expect(
        Directionality.of(tester.element(find.byType(HomeScreen))),
        TextDirection.rtl,
      );
      expect(find.text('الخدمات'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('home-$platform-ar-dark');
      for (final tab in [
        'applications',
        'services',
        'appointments',
        'account',
        'home',
      ]) {
        await tester.tap(find.byKey(ValueKey('home-nav-$tab')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          SystemChrome.latestStyle!.statusBarIconBrightness,
          Brightness.light,
        );
        expect(SystemChrome.latestStyle!.statusBarBrightness, Brightness.dark);
        if (Platform.isAndroid) {
          expect(
            SystemChrome.latestStyle!.systemNavigationBarIconBrightness,
            Brightness.light,
          );
        }
        await binding.takeScreenshot('navigation-$platform-$tab-ar-dark');
      }
      await tester.tap(find.byKey(const ValueKey('home-nav-account')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
      await router.maybePopTop();
      await tester.pumpAndSettle();
      expect(router.current.name, HomeRoute.name);
      scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
      scroll.position.jumpTo(0);
      expect(tester.takeException(), isNull);
    },
  );
}
