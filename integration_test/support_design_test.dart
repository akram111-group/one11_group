import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/support_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Support native form, office, history and isolated ticket submission',
    (tester) async {
      final session = await startFixtureApp();
      await session.signIn();
      final fixture = await SupportFixture.install();
      final settings = getIt<AppSettings>();
      final language = settings.language;
      final theme = settings.themeMode;
      addTearDown(() async {
        await settings.setLanguage(language);
        await settings.setThemeMode(theme);
      });
      await settings.setLanguage(LanguageEnum.english);
      await settings.setThemeMode(ThemeMode.light);
      unawaited(getIt<AppRouter>().push(const SupportRoute()));
      await tester.pumpAndSettle();
      if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
      final platform = Platform.isIOS ? 'ios' : 'android';
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('My tickets (3)'), findsOneWidget);
      await binding.takeScreenshot('support-$platform-en');
      final topic = find.byKey(const ValueKey('support-topic-technicalIssue'));
      await Scrollable.ensureVisible(tester.element(topic), alignment: 0.3);
      await tester.pumpAndSettle();
      await tester.tap(topic);
      await tester.pumpAndSettle();
      final message = find.descendant(
        of: find.byKey(const ValueKey('support-message')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(message, '  Please help me upload my document.  ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final button = find.byKey(const ValueKey('support-open-ticket'));
      await Scrollable.ensureVisible(tester.element(button));
      await tester.pumpAndSettle();
      await binding.takeScreenshot('support-$platform-form');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(fixture.submissions, 1);
      expect(fixture.last!.message, 'Please help me upload my document.');
      expect(find.text('My tickets (4)'), findsOneWidget);
      await binding.takeScreenshot('support-$platform-history');
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Visit us')),
        alignment: 0,
      );
      await tester.pumpAndSettle();
      await binding.takeScreenshot('support-$platform-visit');
      expect(
        find.byKey(const ValueKey('support-social-youtube')).hitTestable(),
        findsOneWidget,
      );
      await settings.setLanguage(LanguageEnum.arabic);
      await settings.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      await binding.takeScreenshot('support-$platform-ar-dark-visit');
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('account-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('support-tab-new')));
      await tester.pumpAndSettle();
      await binding.takeScreenshot('support-$platform-ar-dark');
      expect(tester.takeException(), isNull);
      expect(find.byType(SupportScreen), findsOneWidget);
    },
  );
}
