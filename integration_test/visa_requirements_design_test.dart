import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/visa_actions_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Visa result source rendering, actions, Back retention and RTL', (
    tester,
  ) async {
    await startFixtureApp();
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
    final share = VisaShareFixture(), launcher = VisaLauncherFixture();
    await getIt.unregister<AppShareUtils>();
    getIt.registerSingleton<AppShareUtils>(share);
    await getIt.unregister<LauncherUtils>();
    getIt.registerSingleton<LauncherUtils>(launcher);
    unawaited(getIt<AppRouter>().push(VisaRoute()));
    await tester.pumpAndSettle();
    Future<void> reveal(String key) async {
      await Scrollable.ensureVisible(tester.element(find.byKey(ValueKey(key))));
      await tester.pumpAndSettle();
    }

    Future<void> tap(String key) async {
      await reveal(key);
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }

    await tap('visa-check');
    expect(find.text('Visa required'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('visa-requirements-$platform-en');
    await tap('visa-share');
    expect(share.calls, 1);
    expect(share.text, contains('Design preview'));
    await tap('visa-link-online');
    expect(launcher.uri, Uri.https('smevisa.gov.ao'));
    await reveal('visa-help-apply');
    await binding.takeScreenshot('visa-requirements-$platform-bottom');
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    await tap('visa-result-back');
    await tap('visa-passport');
    await tap('visa-choice-IN');
    await tap('visa-check');
    expect(
      find.byKey(const ValueKey('visa-results-unavailable')),
      findsOneWidget,
    );
    expect(find.text('Visa required'), findsNothing);
    await tap('visa-dialog-close');
    expect(find.text('India'), findsOneWidget);
    await tap('visa-passport');
    await tap('visa-choice-AE');
    await tap('visa-check');
    expect(find.text('Visa required'), findsOneWidget);
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot('visa-requirements-$platform-ar-dark');
    await reveal('visa-help-apply');
    await binding.takeScreenshot('visa-requirements-$platform-ar-dark-bottom');
    expect(tester.takeException(), isNull);
  });
}
