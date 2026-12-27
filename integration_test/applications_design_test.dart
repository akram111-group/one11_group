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
  testWidgets('Applications list and details native preview', (tester) async {
    final fixture = await startFixtureApp();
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
          const HomeRoute(
            children: [
              ApplicationsRoute(children: [ApplicationsOverviewRoute()]),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();
      await capture('applications-list-$platform-${rtl ? 'ar-dark' : 'en'}');
      await tester.tap(find.byKey(const ValueKey('application-CBI-2041')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('application-detail-screen')),
        findsOneWidget,
      );
      await capture('applications-detail-$platform-${rtl ? 'ar-dark' : 'en'}');
      final scroll = find
          .descendant(
            of: find.byKey(const ValueKey('application-detail-screen')),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(scroll).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await capture(
        'applications-progress-$platform-${rtl ? 'ar-dark' : 'en'}',
      );
      expect(
        find.byKey(const ValueKey('application-fees')).hitTestable(),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
