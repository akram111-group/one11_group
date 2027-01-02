import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/presentation/screens/personal_details_screen.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Personal details native editing, birthday and Account refresh', (
    tester,
  ) async {
    final session = await startFixtureApp();
    await session.signIn();
    final fixture = await AccountDesignFixture.install();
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
    await tester.tap(find.byKey(const ValueKey('account-row-personalDetails')));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalDetailsScreen), findsOneWidget);
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    await binding.takeScreenshot(
      'personal-details-${Platform.isIOS ? 'ios' : 'android'}-en',
    );
    await tester.tap(find.text('27 Oct 1980'));
    await tester.pumpAndSettle();
    expect(find.byType(YearPicker), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    final first = find.descendant(
      of: find.byKey(const ValueKey('details-first-name')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(first, 'Updated');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('details-save')),
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('account-editor-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.byKey(const ValueKey('details-save')));
    await tester.pumpAndSettle();
    expect(fixture.lastSaved!.firstName, 'Updated');
    expect(find.byType(PersonalDetailsScreen), findsNothing);
    expect(find.text('Updated Test'), findsOneWidget);
    unawaited(getIt<AppRouter>().push(const PersonalDetailsRoute()));
    await tester.pumpAndSettle();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await binding.takeScreenshot(
      'personal-details-${Platform.isIOS ? 'ios' : 'android'}-ar-dark',
    );
    final email = find.descendant(
      of: find.byKey(const ValueKey('details-email')),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(email);
    expect(tester.widget<EditableText>(email).textDirection, TextDirection.ltr);
    expect(tester.widget<EditableText>(email).textAlign, TextAlign.left);
    final phone = find.descendant(
      of: find.byKey(const ValueKey('details-phone')),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(phone);
    await tester.enterText(phone, '٥٠ ۱۲۳ ٤٥٦٧');
    expect(tester.widget<EditableText>(phone).controller.text, '50 123 4567');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
