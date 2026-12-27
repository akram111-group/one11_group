import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/routes/navigation_service.dart';
import 'package:one11_group/features/auth/presentation/screens/create_account_screen.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/features/auth/presentation/screens/uae_pass_sign_up_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'fixtures/sign_in_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('review welcome and the complete auth navigation on iOS', (
    tester,
  ) async {
    await application.main();
    await tester.pumpAndSettle();
    await SignInFixture.install();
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
    unawaited(router.replaceAll([const WelcomeRoute()]));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('review-welcome-ios-en');

    // The reference welcome has no action; route entry is explicit in this test.
    unawaited(router.push(SignInRoute()));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('review-sign-in-ios-en');
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    await binding.takeScreenshot('review-signup-ios-en');
    final provider = find.byKey(const ValueKey('create-account-uae-pass'));
    await tester.ensureVisible(provider);
    await tester.pumpAndSettle();
    await tester.tap(provider);
    await tester.pumpAndSettle();
    expect(find.byType(UaePassSignUpScreen), findsOneWidget);
    await binding.takeScreenshot('review-uae-pass-ios-en');
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('review-uae-pass-ios-en-bottom');
    await tester.tap(find.byKey(const ValueKey('uae-pass-mobile-sign-in')));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(router.stack.where((e) => e.name == SignInRoute.name), hasLength(1));

    await tester.tap(find.byKey(const ValueKey('sign-in-toggle-mode')));
    await tester.pumpAndSettle();
    for (final entry in {
      'email': 'review@example.com',
      'password': 'test-only-password',
    }.entries) {
      final input = find.descendant(
        of: find.byKey(ValueKey('sign-in-${entry.key}')),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(input);
      await tester.pumpAndSettle();
      await tester.tap(input);
      await tester.enterText(input, entry.value);
      await tester.pumpAndSettle();
    }
    final submit = find.byKey(const ValueKey('sign-in-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    final view = View.of(tester.element(submit));
    expect(
      tester.getRect(submit).top,
      greaterThanOrEqualTo(view.viewPadding.top / view.devicePixelRatio),
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This service is currently unavailable. Please try again later.',
      ),
      findsOneWidget,
    );
    getIt<NavigationService>().messengerKey.currentState?.clearSnackBars();
    await tester.pumpAndSettle();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    final routes = <({String name, PageRouteInfo route})>[
      (name: 'welcome', route: const WelcomeRoute()),
      (name: 'sign-in', route: SignInRoute()),
      (name: 'signup', route: CreateAccountRoute()),
      (name: 'uae-pass', route: UaePassSignUpRoute()),
    ];
    for (final item in routes) {
      unawaited(router.replaceAll([item.route]));
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).last)),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('review-${item.name}-ios-ar-dark');
    }
  });
}
