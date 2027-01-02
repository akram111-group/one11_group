import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/community/presentation/widgets/community_sheet.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/account_fixture.dart';
import 'fixtures/home_reference_fixture.dart';
import 'fixtures/community_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Community modal native profile, selection and isolated joining',
    (tester) async {
      await configureInjection('dev');
      addTearDown(resetInjection);
      final session = await HomeReferenceFixture.install();
      addTearDown(session.close);
      session.session.account.overview = AccountDesignFixture().overview;
      runApp(const App());
      await tester.pumpAndSettle();
      final fixture = await CommunityFixture.install();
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
      Future<void> open() async {
        final button = find.byKey(const ValueKey('account-row-community'));
        await Scrollable.ensureVisible(tester.element(button), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        // Let the Account scroll indicator fade before capturing the sheet.
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pumpAndSettle();
        final card = find.byKey(const ValueKey('account-profile-card'));
        expect(tester.getRect(card).top, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(card).bottom,
          lessThan(tester.getTopLeft(find.byType(CommunitySheet)).dy),
        );
      }

      await open();
      if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
      final platform = Platform.isIOS ? 'ios' : 'android';
      await binding.takeScreenshot('community-$platform-en');
      expect(
        find.descendant(
          of: find.byType(CommunitySheet),
          matching: find.text('Angel Test'),
        ),
        findsOneWidget,
      );
      final later = tester.getSize(
        find.byKey(const ValueKey('community-later')),
      );
      final action = tester.getSize(
        find.byKey(const ValueKey('community-join')),
      );
      expect(later.width / action.width, closeTo(188 / 149, 0.02));
      expect(find.text('+971 50 123 4567'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('community-location')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-choice-abudhabi')));
      await tester.pumpAndSettle();
      final occupation = find.descendant(
        of: find.byKey(const ValueKey('community-occupation')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(occupation, '  Designer  ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final join = find.byKey(const ValueKey('community-join'));
      await Scrollable.ensureVisible(tester.element(join));
      await tester.pumpAndSettle();
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(fixture.joins, 1);
      expect(fixture.last!.communityId, 'abudhabi');
      expect(fixture.last!.occupation, 'Designer');
      expect(find.byType(CommunitySheet), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await open();
      await binding.takeScreenshot('community-$platform-ar-dark');
      await tester.tap(find.byKey(const ValueKey('community-close')));
      await tester.pumpAndSettle();
      expect(find.byType(CommunitySheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
