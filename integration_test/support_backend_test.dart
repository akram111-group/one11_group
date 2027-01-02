import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart' show FormData;
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'package:one11_group/features/support/data/services/support_screenshot_picker.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/home_reference_fixture.dart';
import 'fixtures/support_backend_fixture.dart';

class _SyntheticScreenshot extends SupportScreenshotPicker {
  _SyntheticScreenshot(super.media);

  @override
  Future<SupportScreenshot?> pick() async => SupportScreenshot(
    name: 'screenshot.png',
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'client tickets native ${arabic ? 'Arabic dark' : 'English light'}',
      (tester) async {
        // Flutter resets the binding's lifecycle between test cases.
        if (binding.lifecycleState == null) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        }
        await configureInjection('dev');
        addTearDown(resetInjection);
        final session = await HomeReferenceFixture.install();
        addTearDown(session.close);
        final fixture = await SupportBackendFixture.install();
        await getIt.unregister<SupportScreenshotPicker>();
        getIt.registerSingleton<SupportScreenshotPicker>(
          _SyntheticScreenshot(getIt<MediaPickerUtils>()),
        );
        addTearDown(() => fixture.dio.close(force: true));
        final settings = getIt<SettingsBloc>();
        final language = settings.language, theme = settings.themeMode;
        addTearDown(() async {
          settings.add(SettingsLanguageChanged(language));
          await settings.stream.first;
          settings.add(SettingsThemeChanged(theme));
          await settings.stream.first;
        });
        settings.add(
          SettingsLanguageChanged(
            arabic ? LanguageEnum.arabic : LanguageEnum.english,
          ),
        );
        await settings.stream.first;
        settings.add(
          SettingsThemeChanged(arabic ? ThemeMode.dark : ThemeMode.light),
        );
        await settings.stream.first;
        runApp(const App());
        await tester.pumpAndSettle();
        unawaited(getIt<AppRouter>().push(SupportRoute()));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('support-add-screenshot')),
          findsOneWidget,
        );
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await binding.takeScreenshot(
          'ticket-start-${arabic ? 'ar-dark' : 'en'}',
        );
        await tap(find.byKey(const ValueKey('support-topic-technicalIssue')));
        const subject = "Can't upload my passport scan";
        final subjectField = find.descendant(
          of: find.byKey(const ValueKey('support-subject')),
          matching: find.byType(EditableText),
        );
        await tester.ensureVisible(subjectField);
        await tester.enterText(subjectField, subject);
        final message = find.descendant(
          of: find.byKey(const ValueKey('support-message')),
          matching: find.byType(EditableText),
        );
        await tester.ensureVisible(message);
        await tester.pumpAndSettle();
        await tester.tap(message);
        await tester.pumpAndSettle();
        const initialMessage =
            'When I upload my passport in the Safety Box the app says the file is too large. I tried twice.';
        await tester.enterText(message, initialMessage);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tap(find.byKey(const ValueKey('support-add-screenshot')));
        expect(
          find.byKey(const ValueKey('support-remove-screenshot')),
          findsOneWidget,
        );
        await binding.takeScreenshot(
          'ticket-form-${arabic ? 'ar-dark' : 'en'}',
        );
        await tap(find.byKey(const ValueKey('support-open-ticket')));
        expect(fixture.tickets, hasLength(1));
        final upload =
            fixture.requests.where((r) => r.method == 'POST').single.data
                as FormData;
        expect(upload.files.single.key, 'screenshot');
        expect(upload.files.single.value.filename, 'screenshot.png');
        expect(Map.fromEntries(upload.fields), {
          'topic': 'technical_issue',
          'subject': subject,
          'body': initialMessage,
        });
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        fixture.addHistory();
        fixture.answer(keepOpen: true);
        Future<void> tapKey(String key) => tap(find.byKey(ValueKey(key)));
        await tapKey('support-tab-history');
        expect(find.textContaining('#T-1042'), findsOneWidget);
        expect(find.text(arabic ? 'تم الرد' : 'Answered'), findsOneWidget);
        expect(find.text(arabic ? 'رد جديد' : 'New reply'), findsOneWidget);
        expect(fixture.reads, 0);
        await binding.takeScreenshot(
          'ticket-history-${arabic ? 'ar-dark' : 'en'}',
        );
        await tapKey('support-view-1029');
        expect(find.text('#T-1029'), findsOneWidget);
        expect(find.text('Change appointment date'), findsOneWidget);
        expect(find.byKey(const ValueKey('ticket-reply-input')), findsNothing);
        expect(fixture.reads, 0);
        await tapKey('support-close-ticket');
        expect(find.text(arabic ? 'رد جديد' : 'New reply'), findsOneWidget);
        fixture.tickets.singleWhere((t) => t['id'] == 1042).addAll({
          'status': 'resolved',
          'status_label': 'answered',
        });
        await tapKey('support-view-1042');
        expect(find.text(arabic ? 'تم الرد' : 'Answered'), findsOneWidget);
        expect(find.text('#T-1042'), findsOneWidget);
        expect(find.text(subject), findsOneWidget);
        expect(
          find.text('Could you try again with a JPG under 25 MB?'),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
        expect(binding.lifecycleState, AppLifecycleState.resumed);
        expect(fixture.reads, 1);
        expect(find.text(initialMessage), findsOneWidget);
        expect(
          find.byKey(const ValueKey('ticket-download-11')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('support-view-screenshot')),
          findsOneWidget,
        );
        expect(
          tester.widget<Text>(find.text('111 Group Support')).textDirection,
          TextDirection.ltr,
        );
        expect(
          fixture.requests.any((r) => r.path == 'mobile/support/tickets/1042'),
          isTrue,
        );
        expect(
          fixture.requests.any((r) => r.path.endsWith('/comments')),
          isFalse,
        );
        expect(
          fixture.requests.every(
            (r) => r.headers['Authorization'] == 'Bearer integration-test-only',
          ),
          isTrue,
        );
        await binding.takeScreenshot(
          'ticket-details-${arabic ? 'ar-dark' : 'en'}',
        );
        final field = find.byKey(const ValueKey('ticket-reply-input'));
        await tester.enterText(field, 'Done, thank you!');
        await tapKey('ticket-reply-send');
        expect(fixture.replies, 1);
        expect(find.text('Done, thank you!'), findsOneWidget);
        expect(find.text(arabic ? 'مفتوحة' : 'Open'), findsOneWidget);
        await binding.takeScreenshot(
          'ticket-replied-${arabic ? 'ar-dark' : 'en'}',
        );
        await tapKey('support-close-ticket');
        expect(find.textContaining('Done, thank you!'), findsOneWidget);
        expect(find.text(arabic ? 'رد جديد' : 'New reply'), findsNothing);
        fixture.closeTicket();
        await tapKey('support-view-1042');
        expect(
          find.text(arabic ? 'هذه التذكرة مغلقة.' : 'This ticket is closed.'),
          findsOneWidget,
        );
        expect(field, findsNothing);
        expect(find.byKey(const ValueKey('ticket-reply-send')), findsNothing);
        expect(fixture.reads, 1);
        expect(fixture.replies, 1);
        expect(
          fixture.requests.where((r) => r.method == 'POST').map((r) => r.path),
          [
            'mobile/support/tickets',
            'mobile/support/tickets/1042/read',
            'mobile/support/tickets/1042/messages',
          ],
        );
        await binding.takeScreenshot(
          'ticket-closed-${arabic ? 'ar-dark' : 'en'}',
        );
        await tapKey('support-close-ticket');
        await tap(find.byKey(const ValueKey('support-back')));
        expect(find.byKey(const ValueKey('support-message')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
