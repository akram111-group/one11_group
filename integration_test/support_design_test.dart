import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/home_reference_fixture.dart';
import 'fixtures/support_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Support native form, office, history and isolated ticket submission',
    (tester) async {
      await configureInjection('dev');
      addTearDown(resetInjection);
      final session = await HomeReferenceFixture.install();
      addTearDown(session.close);
      final fixture = await SupportFixture.install();
      runApp(const App());
      await tester.pumpAndSettle();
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
      unawaited(getIt<AppRouter>().push(SupportRoute()));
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
      expect(find.text('Visit us'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('support-tab-new')));
      await tester.pumpAndSettle();
      expect(find.text('Visit us'), findsNothing);
      expect(find.byKey(const ValueKey('support-directions')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('support-social-youtube')),
      );
      await tester.pumpAndSettle();
      await binding.takeScreenshot('support-$platform-contacts');
      expect(
        find.byKey(const ValueKey('support-social-youtube')).hitTestable(),
        findsOneWidget,
      );
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await binding.takeScreenshot('support-$platform-ar-dark-contacts');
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
      unawaited(getIt<AppRouter>().push(const ContactUsRoute()));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('support-directions')), findsOneWidget);
      expect(find.byKey(const ValueKey('support-tab-new')), findsNothing);
    },
  );
}
