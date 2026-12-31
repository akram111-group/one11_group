import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/support_fixture.dart';
import 'helpers/auth_harness.dart';

class _TicketPreview extends SupportFixture {
  _TicketPreview() {
    tickets = [
      SupportTicket(
        id: '1042',
        reference: '1042',
        topic: SupportTopic.technicalIssue,
        message:
            'When I upload my passport in the Safety Box the app says the file is too large. I tried twice.',
        subject: "Can't upload my passport scan",
        status: SupportTicketStatus.open,
        hasNewReply: true,
        createdAt: today(9, 12),
        comments: [
          SupportTicketComment(
            id: '12',
            message: 'Could you try again with a JPG under 25 MB?',
            author: '111 Group Support',
            createdAt: today(10, 40),
          ),
        ],
      ),
      SupportTicket(
        id: '1037',
        reference: '1037',
        topic: SupportTopic.payments,
        message: 'Payment shows as overdue',
        status: SupportTicketStatus.answered,
        createdAt: DateTime(2026, 12, 2),
        comments: const [
          SupportTicketComment(
            id: '8',
            message: "We've received your receipt and updated the status.",
            author: '111 Group Support',
          ),
        ],
      ),
      SupportTicket(
        id: '1029',
        reference: '1029',
        topic: SupportTopic.application,
        message: 'Change appointment date',
        status: SupportTicketStatus.closed,
        createdAt: DateTime(2026, 11, 18),
        comments: const [
          SupportTicketComment(
            id: '7',
            message: 'Your appointment has been moved to Monday.',
            author: '111 Group Support',
          ),
          SupportTicketComment(
            id: '9',
            message: 'Thank you, that works for me.',
            mine: true,
          ),
        ],
      ),
    ];
  }
  DateTime today(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  final avatar = File(
    'test/fixtures/ticket_preview_avatar.png',
  ).readAsBytesSync();
  int imageReads = 0;
  @override
  Future<Either<Failure, SupportScreenshot>> getScreenshot(String id) async {
    imageReads++;
    return Right(SupportScreenshot(name: 'screenshot.png', bytes: avatar));
  }

  @override
  Future<Either<Failure, SupportTicket>> getTicket(String reference) async {
    final item = tickets.first;
    if (reference != item.reference) return super.getTicket(reference);
    return Right(
      SupportTicket(
        id: item.id,
        reference: item.reference,
        topic: item.topic,
        subject: item.subject,
        message: item.message,
        createdAt: item.createdAt,
        status: item.status,
        authorName: 'Test',
        avatar: Uri.dataFromBytes(avatar, mimeType: 'image/png'),
        hasScreenshot: true,
        screenshotName: 'screenshot.png',
        screenshotBytes: 320 * 1024,
        initialAttachment: const SupportAttachment(
          messageId: '18',
          name: 'screenshot.png',
          mimeType: 'image/png',
          size: 320 * 1024,
        ),
        comments: [
          SupportTicketComment(
            id: '1',
            attachment: const SupportAttachment(
              messageId: '1',
              name: 'Upload guide.pdf',
              mimeType: 'application/pdf',
              size: 90500,
            ),
            author: '111 Group Support',
            message:
                'Thanks for reporting this. Files must be less than 25 MB. Could you try again with a JPG or a smaller PDF?',
            createdAt: today(10, 5),
          ),
          SupportTicketComment(
            id: '2',
            mine: true,
            message: 'Done, it worked with the JPG. Thank you!',
            createdAt: today(10, 31),
          ),
        ],
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  tearDown(resetInjection);
  testWidgets(
    'Figma ticket list and details use real widgets with isolated preview data',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      tester.view.padding = const FakeViewPadding(top: 38, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 38, bottom: 24);
      addTearDown(tester.view.reset);
      final fixture = _TicketPreview();
      final preview = await pumpAuthApp(
        tester,
        route: SupportRoute(),
        afterInjection: () async {
          await getIt.unregister<SupportRepository>();
          getIt.registerSingleton<SupportRepository>(fixture);
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'preview-only'),
          );
        },
      );
      Finder key(String name) => find.byKey(ValueKey(name));
      Future<void> tap(String name) async {
        await tester.ensureVisible(key(name));
        await tester.pumpAndSettle();
        await tester.tap(key(name));
        await tester.pumpAndSettle();
      }

      Future<void> capture(String name) async {
        if (!const bool.fromEnvironment('TICKET_PREVIEW')) return;
        final boundary =
            preview.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('tmp/ticket-design/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('technical-support');
      await tap('support-tab-history');
      expect(find.text('My tickets (3)'), findsOneWidget);
      expect(find.text('New reply'), findsOneWidget);
      expect(find.text('Answered'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      await capture('my-tickets');
      await tap('support-view-1042');
      await tester.runAsync(
        () =>
            precacheImage(MemoryImage(fixture.avatar), preview.currentContext!),
      );
      await tester.pumpAndSettle();
      expect(find.text('#T-1042'), findsOneWidget);
      expect(find.text('You'), findsNWidgets(2));
      expect(find.text('screenshot.png · 320 KB'), findsOneWidget);
      expect(key('ticket-reply-send').hitTestable(), findsOneWidget);
      expect(key('ticket-download-18'), findsOneWidget);
      expect(key('ticket-download-1'), findsOneWidget);
      await capture('ticket-details');
      expect(fixture.imageReads, 0);
      await tap('support-view-screenshot');
      expect(fixture.imageReads, 1);
      await tester.enterText(
        key('ticket-reply-input'),
        'Thank you for the update!',
      );
      await tap('ticket-reply-send');
      expect(fixture.replies, 1);
      expect(find.text('Thank you for the update!'), findsOneWidget);
      expect(fixture.submissions, 0);
      await tap('support-close-ticket');
      expect(find.text('My tickets (3)'), findsOneWidget);
      await tap('support-view-1029');
      expect(key('ticket-reply-send'), findsNothing);
      await capture('closed-ticket');
      await tap('support-close-ticket');
      unawaited(getIt<AppRouter>().push(const ContactUsRoute()));
      await tester.pumpAndSettle();
      expect(key('support-tab-history'), findsNothing);
      expect(find.textContaining('Keep these up to date'), findsNothing);
      await capture('contact-us');
      expect(tester.takeException(), isNull);
    },
  );
}
