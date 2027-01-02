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

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Payments source list, filters, details and safe-area actions', (
    tester,
  ) async {
    final fixture = await startFixtureApp();
    await tester.pumpAndSettle();
    await fixture.signIn();
    final settings = getIt<SettingsBloc>();
    final language = settings.language, theme = settings.themeMode;
    addTearDown(() async {
      settings.add(SettingsLanguageChanged(language));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(theme));
      await settings.stream.first;
    });
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    final platform = Platform.isIOS ? 'ios' : 'android';
    Future<void> capture(String name) async {
      await binding.reassembleApplication();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      await Scrollable.ensureVisible(tester.element(target), alignment: .3);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final rtl in [false, true]) {
      settings.add(
        SettingsLanguageChanged(
          rtl ? LanguageEnum.arabic : LanguageEnum.english,
        ),
      );
      await settings.stream.first;
      settings.add(
        SettingsThemeChanged(rtl ? ThemeMode.dark : ThemeMode.light),
      );
      await settings.stream.first;
      unawaited(
        getIt<AppRouter>().replaceAll([
          HomeRoute(
            children: [
              AccountRoute(
                children: [const AccountOverviewRoute(), PaymentsRoute()],
              ),
            ],
          ),
        ], updateExistingRoutes: false),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('payments-screen')), findsOneWidget);
      await tap('payments-filter-all');
      final initialScroll = find
          .descendant(
            of: find.byKey(const ValueKey('payments-screen')),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(initialScroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      await capture('payments-list-$platform-${rtl ? 'ar-dark' : 'en'}');
      final scroll = find
          .descendant(
            of: find.byKey(const ValueKey('payments-screen')),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(scroll).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await capture('payments-list-bottom-$platform-${rtl ? 'ar-dark' : 'en'}');
      position.jumpTo(0);
      await tester.pumpAndSettle();
      await tap('payments-filter-due');
      expect(find.byKey(const ValueKey('invoice-INV-2041-03')), findsNothing);
      await tap('invoice-INV-2041-02');
      expect(
        find.byKey(const ValueKey('payment-detail-screen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('payment-pay')).hitTestable(),
        findsOneWidget,
      );
      await capture('payment-detail-$platform-${rtl ? 'ar-dark' : 'en'}');
      await tap('payments-back');
      await tap('payments-filter-paid');
      await tap('invoice-INV-2041-01');
      expect(find.byKey(const ValueKey('payment-pay')), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
}
