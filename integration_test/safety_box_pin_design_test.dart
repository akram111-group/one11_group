import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/presentation/screens/safety_box_pin_screen.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'PIN native entry, validation and Account refresh with isolated data',
    (tester) async {
      final session = await startFixtureApp();
      await session.signIn();
      final fixture = await AccountDesignFixture.install(
        pinStatus: SafetyBoxPinStatus.notSet,
      );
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
        getIt<AppRouter>().push(const HomeRoute(children: [AccountRoute()])),
      );
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('account-row-safetyBoxPin'));
      await Scrollable.ensureVisible(tester.element(row), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxPinScreen), findsOneWidget);
      if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
      final platform = Platform.isIOS ? 'ios' : 'android';
      await binding.takeScreenshot('safety-box-pin-$platform-en');
      Finder field(String name) => find.descendant(
        of: find.byKey(ValueKey(name)),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field('pin-new'), '5826');
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(field('pin-confirm')).focusNode.hasFocus,
        isTrue,
      );
      expect(tester.widget<EditableText>(field('pin-new')).obscureText, isTrue);
      await tester.enterText(field('pin-confirm'), '5827');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('pin-save'));
      await tester.scrollUntilVisible(
        save,
        250,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('account-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('The PINs do not match.'), findsOneWidget);
      expect(fixture.pinSaves, 0);
      await tester.enterText(field('pin-confirm'), '5826');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(save));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(fixture.pinSaves, 1);
      expect(fixture.overview.pinStatus, SafetyBoxPinStatus.configured);
      expect(find.byType(SafetyBoxPinScreen), findsNothing);
      expect(find.text('Set'), findsOneWidget);
      unawaited(getIt<AppRouter>().push(const SafetyBoxPinRoute()));
      await tester.pumpAndSettle();
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await binding.takeScreenshot('safety-box-pin-$platform-ar-dark');
      await tester.enterText(field('pin-new'), '٥٨٢٦');
      await tester.enterText(field('pin-confirm'), '۵۸۲۶');
      expect(
        tester.widget<EditableText>(field('pin-new')).controller.text,
        '5826',
      );
      expect(
        tester.widget<EditableText>(field('pin-confirm')).controller.text,
        '5826',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
