import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/appointments_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Appointments Calendar and List source, navigation and retained selection',
    (tester) async {
      final fixture = await startFixtureApp();
      // Mount the initial router before replacing its stack. Without this,
      // startup navigation can race the explicit Appointments route.
      await tester.pumpAndSettle();
      await fixture.signIn();
      await installDesignAppointments();
      final settings = getIt<SettingsBloc>();
      final language = settings.language, theme = settings.themeMode;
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
        getIt<AppRouter>().replaceAll([
          const HomeRoute(children: [AppointmentsRoute()]),
        ]),
      );
      await tester.pumpAndSettle();
      if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
      final platform = Platform.isIOS ? 'ios' : 'android';
      Future<void> capture(String name) async {
        await binding.reassembleApplication();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        await binding.takeScreenshot(name);
      }

      Finder scroll(bool list) => find
          .descendant(
            of: find.byKey(
              PageStorageKey(
                list ? 'appointments-list-scroll' : 'appointments-scroll',
              ),
            ),
            matching: find.byType(Scrollable),
          )
          .first;
      Future<void> top({bool list = false}) async {
        tester.state<ScrollableState>(scroll(list)).position.jumpTo(0);
        await tester.pumpAndSettle();
      }

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await capture('appointments-calendar-$platform-en');
      final day = find.byKey(const ValueKey('appointments-day-12'));
      await Scrollable.ensureVisible(tester.element(day));
      await tester.pumpAndSettle();
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(find.text('CBI consultation'), findsOneWidget);
      await top();
      await tester.tap(find.byKey(const ValueKey('appointments-next-month')));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Biometrics appointment'), findsOneWidget);
      await top();
      await tester.tap(find.byKey(const ValueKey('appointments-list-tab')));
      await tester.pumpAndSettle();
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Past'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await capture('appointments-list-$platform-en');
      final position = tester.state<ScrollableState>(scroll(true)).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final last = find.byKey(
        const ValueKey('appointment-item-design-attestation'),
      );
      expect(
        tester.getRect(last).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const ValueKey('home-navigation-bar'))).top,
        ),
      );
      await capture('appointments-list-$platform-bottom');
      await top(list: true);
      await tester.tap(find.byKey(const ValueKey('appointments-calendar-tab')));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Biometrics appointment'), findsOneWidget);
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await top();
      await capture('appointments-calendar-$platform-ar-dark');
      await tester.tap(find.byKey(const ValueKey('appointments-list-tab')));
      await tester.pumpAndSettle();
      await capture('appointments-list-$platform-ar-dark');
      expect(tester.takeException(), isNull);
    },
  );
}
