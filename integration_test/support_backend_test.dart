import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/support_backend_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'client tickets native ${arabic ? 'Arabic dark' : 'English light'}',
      (tester) async {
        final session = await startFixtureApp();
        await session.signIn();
        final fixture = await SupportBackendFixture.install();
        addTearDown(() => fixture.dio.close(force: true));
        final settings = getIt<SettingsBloc>();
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
        await tester.pumpAndSettle();
        unawaited(getIt<AppRouter>().push(SupportRoute()));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('support-add-screenshot')),
          findsNothing,
        );
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tap(find.byKey(const ValueKey('support-topic-technicalIssue')));
        final message = find.descendant(
          of: find.byKey(const ValueKey('support-message')),
          matching: find.byType(EditableText),
        );
        await tester.ensureVisible(message);
        await tester.pumpAndSettle();
        await tester.tap(message);
        await tester.pumpAndSettle();
        await tester.enterText(message, 'Upload fails.');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await binding.takeScreenshot(
          'ticket-form-${arabic ? 'ar-dark' : 'en'}',
        );
        await tap(find.byKey(const ValueKey('support-open-ticket')));
        expect(fixture.tickets, hasLength(1));
        expect(fixture.requests.where((r) => r.method == 'POST').single.data, {
          'name': 'Angel Test',
          'message': '[Topic: Technical issue]\nUpload fails.',
        });
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tap(find.byKey(const ValueKey('support-view-42')));
        expect(find.text('We are checking this.'), findsOneWidget);
        expect(
          fixture.requests.any(
            (r) => r.path == 'contact-us/tickets/CT-20261221-ABC123',
          ),
          isTrue,
        );
        expect(
          fixture.requests.any(
            (r) => r.path == 'contact-us/tickets/42/comments',
          ),
          isTrue,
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
        await tap(find.byKey(const ValueKey('support-close-ticket')));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
