import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'save_box_repository_test.dart' show TestFile;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'package:one11_group/features/support/data/services/support_contact_actions.dart';
import 'package:one11_group/features/support/data/services/support_screenshot_picker.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:one11_group/features/support/presentation/widgets/support_ticket_detail.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/support_fixture.dart';
import 'helpers/auth_harness.dart';

class _Launcher extends LauncherUtils {
  final calls = <String>[];
  bool result = true;
  @override
  Future<bool> call(String phone) async {
    calls.add('tel:$phone');
    return result;
  }

  @override
  Future<bool> email(String email, {String? subject}) async {
    calls.add('mailto:$email');
    return result;
  }

  @override
  Future<bool> openWebsite(Uri uri) async {
    calls.add(uri.toString());
    return result;
  }
}

class _ScreenshotPicker extends SupportScreenshotPicker {
  _ScreenshotPicker(super.media);
  SupportScreenshot? result;
  Exception? error;
  @override
  Future<SupportScreenshot?> pick() async {
    if (error != null) throw error!;
    return result;
  }
}

class _DelayedSupport extends SupportFixture {
  final response = Completer<Either<Failure, SupportTicket>>();
  @override
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) {
    submissions++;
    last = input;
    return response.future;
  }
}

class _Files extends Fake implements MediaPickerUtils {
  List<PlatformFile> selected = [];
  @override
  Future<List<PlatformFile>> pickFiles({
    List<String>? extensions,
    bool multiple = false,
  }) async => selected;
}

class _ClientSupport extends SupportFixture {
  @override
  bool get supportsAttachments => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<SupportFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    SupportFixture? fixture,
    bool guest = false,
    _Launcher? launcher,
  }) async {
    final repo = fixture ?? SupportFixture();
    await pumpAuthApp(
      tester,
      route: SupportRoute(),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<SupportRepository>();
        getIt.registerSingleton<SupportRepository>(repo);
        if (launcher != null) {
          await getIt.unregister<SupportContactActions>();
          getIt.registerSingleton(
            SupportContactActions(SupportContactConfig(), launcher),
          );
        }
        if (!guest) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'support-test'),
          );
        }
      },
    );
    return repo;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final scroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('account-editor-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    for (var i = 0; finder.evaluate().isEmpty && i < 30; i++) {
      scroll.position.jumpTo(
        (scroll.position.pixels + 300).clamp(
          0,
          scroll.position.maxScrollExtent,
        ),
      );
      await tester.pump();
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
    await tester.pumpAndSettle();
  }

  Finder message() => find.descendant(
    of: find.byKey(const ValueKey('support-message')),
    matching: find.byType(EditableText),
  );
  Future<void> fill(WidgetTester tester) async {
    final topic = find.byKey(const ValueKey('support-topic-technicalIssue'));
    await reveal(tester, topic);
    await tester.tap(topic);
    await tester.pumpAndSettle();
    await reveal(tester, message());
    await tester.enterText(message(), '  Please help me upload my document.  ');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('support-open-ticket'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets('Support fits $size $language $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetViewPadding();
              tester.view.resetPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            expect(find.byType(SupportScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
            final directions = find.byKey(const ValueKey('support-directions'));
            expect(directions, findsNothing);
            final social = find.byKey(const ValueKey('support-social-youtube'));
            await reveal(tester, social);
            expect(social.hitTestable(), findsOneWidget);
            expect(
              tester.getRect(social).bottom,
              lessThanOrEqualTo(size.height - 24),
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('empty topic and message never submit', (tester) async {
    final repo = await open(tester);
    await submit(tester);
    expect(repo.submissions, 0);
    expect(
      tester
          .widget<BaseElevatedButton>(
            find.byKey(const ValueKey('support-open-ticket')),
          )
          .onPressed,
      isNull,
    );
  });
  testWidgets(
    'ticket opens full screen and Back goes through history without losing a draft',
    (tester) async {
      final fixture = await open(tester);
      await fill(tester);
      final tab = find.byKey(const ValueKey('support-tab-history'));
      await reveal(tester, tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(find.text('Visit us'), findsNothing);
      expect(find.text('Call us'), findsNothing);
      expect(find.text('Support tickets'), findsOneWidget);
      final tile = find.byKey(const ValueKey('support-view-1'));
      await reveal(tester, tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const ValueKey('support-ticket-page'))),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
      expect(find.text('#${fixture.tickets.first.reference}'), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('support-close-ticket')));
      await tester.pumpAndSettle();
      expect(tile, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('support-back')));
      await tester.pumpAndSettle();
      expect(find.text('Call us'), findsOneWidget);
      expect(
        tester.widget<EditableText>(message()).controller.text,
        '  Please help me upload my document.  ',
      );
      expect(fixture.submissions, 0);
    },
  );
  for (final size in [const Size(280, 653), const Size(568, 320)]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'long ticket details scroll at $size $language $theme large text',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.platformDispatcher.textScaleFactorTestValue = 3;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetViewPadding();
              tester.view.resetPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            final fixture = _ClientSupport();
            fixture.tickets = [
              SupportTicket(
                id: '42',
                reference: 'CT-20261221-ABC123',
                topic: SupportTopic.technicalIssue,
                message: List.filled(
                  60,
                  'Please help with my document.',
                ).join(' '),
                createdAt: DateTime.utc(2026, 12, 21),
                status: SupportTicketStatus.open,
                comments: [
                  SupportTicketComment(
                    id: '7',
                    author: 'Support team',
                    message: List.filled(
                      60,
                      'We are checking your documents.',
                    ).join(' '),
                  ),
                ],
              ),
            ];
            await open(
              tester,
              fixture: fixture,
              language: language,
              theme: theme,
            );
            unawaited(
              SupportTicketDetail.open(
                tester.element(find.byType(SupportScreen)),
                fixture.tickets.first.reference,
              ),
            );
            await tester.pumpAndSettle();
            final close = find.byKey(const ValueKey('support-close-ticket'));
            expect(close.hitTestable(), findsOneWidget);
            expect(tester.getRect(close).top, greaterThanOrEqualTo(24));
            await tester.drag(
              find.byKey(const ValueKey('support-ticket-detail-scroll')),
              const Offset(0, -400),
            );
            await tester.pumpAndSettle();
            expect(close.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.tap(close);
            await tester.pumpAndSettle();
          },
        );
      }
    }
  }
  testWidgets(
    'Arabic history keeps Latin references and English messages readable',
    (tester) async {
      final fixture = _ClientSupport()
        ..tickets = [
          const SupportTicket(
            id: '42',
            reference: 'CT-20261221-ABC123',
            topic: SupportTopic.application,
            message: 'Upload failed.',
            subject: 'Passport upload',
            createdAt: null,
            status: SupportTicketStatus.open,
            comments: [
              SupportTicketComment(
                id: '7',
                message: 'Try again.',
                author: 'Support',
              ),
            ],
          ),
        ];
      await open(tester, fixture: fixture, language: LanguageEnum.arabic);
      final tab = find.byKey(const ValueKey('support-tab-history'));
      await reveal(tester, tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(find.text('Support: Try again.'), findsOneWidget);
      expect(find.text('Passport upload'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('support-view-42')));
      await tester.pumpAndSettle();
      for (final text in [
        '#CT-20261221-ABC123',
        'Upload failed.',
        'Try again.',
      ]) {
        expect(
          tester.widget<Text>(find.text(text)).textDirection,
          TextDirection.ltr,
        );
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('support-view-42')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('support-message')), findsOneWidget);
    },
  );
  testWidgets('client API does not offer an unsupported screenshot upload', (
    tester,
  ) async {
    await open(tester, fixture: _ClientSupport());
    expect(find.byKey(const ValueKey('support-add-screenshot')), findsNothing);
    expect(find.text('Screenshots unavailable'), findsOneWidget);
  });
  testWidgets('blank or oversized message keeps Open ticket disabled', (
    tester,
  ) async {
    final repo = await open(tester);
    await fill(tester);
    await reveal(tester, message());
    await tester.enterText(message(), '  ');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BaseElevatedButton>(
            find.byKey(const ValueKey('support-open-ticket')),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(
      message(),
      List.filled(SupportTicketInput.maxMessageLength + 1, 'x').join(),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BaseElevatedButton>(
            find.byKey(const ValueKey('support-open-ticket')),
          )
          .onPressed,
      isNull,
    );
    expect(repo.submissions, 0);
  });
  testWidgets('own ticket opens the conversation and clears them on sign-out', (
    tester,
  ) async {
    final fixture = _ClientSupport();
    fixture.tickets = [
      const SupportTicket(
        id: '42',
        reference: 'CT-20261221-ABC123',
        topic: null,
        message: 'A web ticket',
        createdAt: null,
        status: SupportTicketStatus.inProgress,
        comments: [
          SupportTicketComment(
            id: '7',
            message: 'We are checking this.',
            author: 'Support',
          ),
        ],
      ),
    ];
    await open(tester, fixture: fixture);
    final history = find.byKey(const ValueKey('support-tab-history'));
    await reveal(tester, history);
    await tester.tap(history);
    await tester.pumpAndSettle();
    final detail = find.byKey(const ValueKey('support-view-42'));
    await reveal(tester, detail);
    await tester.tap(detail);
    await tester.pumpAndSettle();
    expect(find.text('We are checking this.'), findsOneWidget);
    expect(find.text('Send a Message'), findsOneWidget);
    expect(find.byKey(const ValueKey('ticket-reply-input')), findsOneWidget);
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(find.text('We are checking this.'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('support-close-ticket')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('support-ticket-42')), findsNothing);
  });
  Future<SupportFixture> conversation(
    WidgetTester tester, {
    SupportTicketStatus status = SupportTicketStatus.answered,
    bool unread = false,
    bool? canReply,
  }) async {
    final repo = SupportFixture()
      ..tickets = [
        SupportTicket(
          id: '42',
          reference: '42',
          topic: SupportTopic.other,
          message: 'Hello there',
          createdAt: null,
          status: status,
          hasNewReply: unread,
          canReply: canReply,
          comments: const [
            SupportTicketComment(
              id: '13',
              author: 'Support',
              message: 'How can I help?',
            ),
          ],
        ),
      ];
    await open(tester, fixture: repo);
    unawaited(
      SupportTicketDetail.open(
        tester.element(find.byType(SupportScreen)),
        '42',
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  Finder key(String name) => find.byKey(ValueKey(name));
  Future<void> tap(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name));
    await tester.pumpAndSettle();
    await tester.tap(key(name));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'hidden conversation is acknowledged only after returning to foreground',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final repo = await conversation(tester, unread: true);
      expect(repo.reads, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(repo.reads, 1);
    },
  );

  testWidgets(
    'read acknowledgement follows display, draft survives 422, double tap posts once',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final repo = await conversation(tester, unread: true);
      await tester.pumpAndSettle();
      expect(repo.reads, 1);
      expect(repo.tickets.single.hasNewReply, isFalse);
      await tap(tester, 'ticket-reply-send');
      expect(repo.replies, 0);
      final field = key('ticket-reply-input');
      await tester.enterText(field, '  Please review.  ');
      repo.replyFailure = const ServerFailure(
        errorCode: ServerErrorCode.wrongInput,
        statusCode: 422,
        message: 'Please try another file.',
      );
      await tap(tester, 'ticket-reply-send');
      expect(find.text('Please try another file.'), findsOneWidget);
      expect(
        tester.widget<TextField>(field).controller!.text,
        '  Please review.  ',
      );
      repo.replyFailure = null;
      await tester.tap(key('ticket-reply-send'));
      await tester.tap(key('ticket-reply-send'));
      await tester.pumpAndSettle();
      expect(repo.replies, 2);
      expect(repo.reads, 1);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Please review.'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    },
  );

  testWidgets(
    'screenshot alone survives a failed send and appears as an attachment on success',
    (tester) async {
      final repo = await conversation(tester);
      final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 1]);
      await getIt.unregister<MediaPickerUtils>();
      getIt.registerSingleton<MediaPickerUtils>(
        _Files()..selected = [TestFile(name: 'screenshot.png', bytes: png)],
      );
      await tester.enterText(key('ticket-reply-input'), '   ');
      await tap(tester, 'ticket-reply-send');
      expect(repo.replies, 0);
      expect(find.text('Type a message or attach a file.'), findsOneWidget);
      await tap(tester, 'ticket-reply-attach');
      expect(find.text('Type a message or attach a file.'), findsNothing);
      repo.replyFailure = const ServerFailure(
        errorCode: ServerErrorCode.wrongInput,
        statusCode: 422,
      );
      await tap(tester, 'ticket-reply-send');
      expect(repo.replies, 1);
      expect(key('ticket-reply-remove'), findsOneWidget);
      expect(find.text('screenshot.png'), findsOneWidget);
      repo.replyFailure = null;
      await tap(tester, 'ticket-reply-send');
      expect(repo.replies, 2);
      expect(repo.lastFile!.bytes, png);
      expect(repo.tickets.single.latestReply!.message, isEmpty);
      expect(key('ticket-reply-remove'), findsNothing);
      expect(key('ticket-download-reply-2'), findsOneWidget);
    },
  );

  testWidgets(
    'an allowed file can be removed or sent, cancellation and invalid files preserve the draft',
    (tester) async {
      final repo = await conversation(tester);
      final picker = _Files();
      await getIt.unregister<MediaPickerUtils>();
      getIt.registerSingleton<MediaPickerUtils>(picker);
      await tester.enterText(key('ticket-reply-input'), 'Review this file');
      await tap(tester, 'ticket-reply-attach');
      expect(key('ticket-reply-remove'), findsNothing);
      picker.selected = [TestFile(name: 'test.pdf', bytes: Uint8List(4))];
      await tap(tester, 'ticket-reply-attach');
      expect(find.textContaining('Choose a PDF'), findsOneWidget);
      final pdf = Uint8List.fromList([37, 80, 68, 70, 45, 49]);
      picker.selected = [TestFile(name: 'test.pdf', bytes: pdf)];
      await tap(tester, 'ticket-reply-attach');
      expect(find.text('test.pdf'), findsOneWidget);
      await tap(tester, 'ticket-reply-remove');
      expect(find.text('test.pdf'), findsNothing);
      await tap(tester, 'ticket-reply-attach');
      await tap(tester, 'ticket-reply-send');
      expect(repo.replies, 1);
      expect(repo.lastFile!.bytes, pdf);
      expect(key('ticket-reply-remove'), findsNothing);
      expect(repo.tickets.single.latestReply?.message, 'Review this file');
    },
  );
  for (final status in [SupportTicketStatus.closed, SupportTicketStatus.open]) {
    testWidgets(
      'no draft or send action when status=$status and can_reply=false',
      (tester) async {
        final repo = await conversation(
          tester,
          status: status,
          canReply: false,
        );
        expect(key('ticket-reply-input'), findsNothing);
        expect(key('ticket-reply-attach'), findsNothing);
        expect(key('ticket-reply-send'), findsNothing);
        expect(repo.reads, 0);
        expect(repo.replies, 0);
      },
    );
  }
  testWidgets('409 closes the composer without another send', (tester) async {
    final repo = await conversation(tester);
    repo.replyFailure = const ServerFailure(
      errorCode: ServerErrorCode.unknown,
      statusCode: 409,
    );
    await tester.enterText(key('ticket-reply-input'), 'Hello');
    await tap(tester, 'ticket-reply-send');
    expect(find.text('This ticket is closed.'), findsOneWidget);
    expect(key('ticket-reply-send'), findsNothing);
    expect(repo.replies, 1);
  });

  testWidgets('valid ticket is trimmed and refreshes actual count/history', (
    tester,
  ) async {
    final repo = await open(tester);
    expect(find.text('My tickets (3)'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('support-subject')),
        matching: find.byType(EditableText),
      ),
      ' Document upload ',
    );
    await fill(tester);
    await submit(tester);
    expect(repo.submissions, 1);
    expect(repo.last!.subject, 'Document upload');
    expect(repo.last!.message, 'Please help me upload my document.');
    expect(repo.last!.topic, SupportTopic.technicalIssue);
    expect(find.text('My tickets (4)'), findsOneWidget);
    expect(find.byKey(const ValueKey('support-ticket-new-1')), findsOneWidget);
    expect(find.text('Your support ticket has been opened.'), findsOneWidget);
  });
  testWidgets('failed ticket preserves form and screenshot for retry', (
    tester,
  ) async {
    final repo = await open(tester);
    repo.submitFailure = const ServerFailure(
      errorCode: ServerErrorCode.timeout,
    );
    await fill(tester);
    await submit(tester);
    expect(repo.submissions, 1);
    expect(
      find.text(
        'Your ticket may have been created. Check My tickets before trying again.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(message()).controller.text,
      'Please help me upload my document.',
    );
    repo.submitFailure = null;
    await submit(tester);
    expect(repo.submissions, 2);
  });
  testWidgets('503 keeps the screenshot and draft when checking My tickets', (
    tester,
  ) async {
    final repo = await open(tester);
    repo.submitFailure = const ServerFailure(
      errorCode: ServerErrorCode.serverError,
      statusCode: 503,
    );
    final image = await rootBundle.load(Assets.icons.png.account.avatar.path);
    final picker = _ScreenshotPicker(getIt<MediaPickerUtils>())
      ..result = SupportScreenshot(
        name: 'screen.png',
        bytes: image.buffer.asUint8List(),
      );
    await getIt.unregister<SupportScreenshotPicker>();
    getIt.registerSingleton<SupportScreenshotPicker>(picker);
    await fill(tester);
    for (final key in [
      'support-add-screenshot',
      'support-open-ticket',
      'support-tab-history',
      'support-tab-new',
    ]) {
      final target = find.byKey(ValueKey(key));
      await reveal(tester, target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    expect(repo.submissions, 1);
    expect(repo.lastScreenshot?.name, 'screen.png');
    expect(find.text('screen.png'), findsOneWidget);
    expect(
      find.textContaining('We couldn’t confirm the screenshot upload'),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(message()).controller.text,
      'Please help me upload my document.',
    );
    final remove = find.byKey(const ValueKey('support-remove-screenshot'));
    await reveal(tester, remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('We couldn’t confirm the screenshot upload'),
      findsNothing,
    );
    expect(repo.submissions, 1);
  });
  testWidgets('history supports failed load, retry and confirmed empty state', (
    tester,
  ) async {
    final repo = SupportFixture()
      ..loadFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    final tab = find.byKey(const ValueKey('support-tab-history'));
    await reveal(tester, tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    repo.loadFailure = null;
    repo.tickets = [];
    final retry = find.text('Try again');
    await reveal(tester, retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('You have no support tickets yet.'), findsOneWidget);
    expect(find.text('My tickets (0)'), findsOneWidget);
  });
  testWidgets('guests never request tickets and sign-in returns to Support', (
    tester,
  ) async {
    final repo = await open(tester, guest: true);
    expect(repo.loads, 0);
    expect(find.text('My tickets (3)'), findsNothing);
    final tab = find.byKey(const ValueKey('support-tab-history'));
    await reveal(tester, tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    final signin = find.byKey(const ValueKey('support-sign-in'));
    await reveal(tester, signin);
    await tester.tap(signin);
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    await getIt<AuthBloc>().signIn(
      const SessionTokens(accessToken: 'support-login-test'),
    );
    tester.widget<SignInScreen>(find.byType(SignInScreen)).onAuthenticated!();
    await tester.pumpAndSettle();
    expect(repo.loads, 1);
    expect(find.byType(SupportScreen), findsOneWidget);
  });
  testWidgets('duplicate submit blocked and late result after Back ignored', (
    tester,
  ) async {
    final repo = _DelayedSupport();
    await open(tester, fixture: repo);
    await fill(tester);
    final button = find.byKey(const ValueKey('support-open-ticket'));
    await reveal(tester, button);
    final callback = tester.widget<BaseElevatedButton>(button).onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(repo.submissions, 1);
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    repo.response.complete(Right(repo.tickets.first));
    await tester.pumpAndSettle();
    expect(find.byType(SupportScreen), findsNothing);
    expect(find.text('Your support ticket has been opened.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('screenshot cancel, validation, add and removal', (tester) async {
    final repo = await open(tester);
    final picker = _ScreenshotPicker(getIt<MediaPickerUtils>());
    await getIt.unregister<SupportScreenshotPicker>();
    getIt.registerSingleton<SupportScreenshotPicker>(picker);
    final add = find.byKey(const ValueKey('support-add-screenshot'));
    await reveal(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('support-remove-screenshot')),
      findsNothing,
    );
    picker.error = const ProfilePhotoException(ProfilePhotoError.tooLarge);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Choose an image up to 5 MB.'), findsOneWidget);
    picker.error = null;
    final data = await rootBundle.load(Assets.icons.png.account.avatar.path);
    picker.result = SupportScreenshot(
      name: 'screen.jpg',
      bytes: data.buffer.asUint8List(),
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('screen.jpg'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('support-remove-screenshot')));
    await tester.pumpAndSettle();
    expect(add, findsOneWidget);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await fill(tester);
    await submit(tester);
    expect(repo.lastScreenshot!.name, 'screen.jpg');
  });
  testWidgets('sign-out clears private history and draft', (tester) async {
    final repo = await open(tester);
    await fill(tester);
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(message()).controller.text, '');
    expect(find.text('My tickets (3)'), findsNothing);
    expect(repo.submissions, 0);
  });
  testWidgets(
    'contact actions distinguish direct WhatsApp from the CMS channel',
    (tester) async {
      final launcher = _Launcher();
      await open(tester, launcher: launcher, guest: true);
      for (final name in ['call', 'email', 'whatsapp']) {
        final button = find.byKey(ValueKey('support-contact-$name'));
        await reveal(tester, button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      final channel = find.byKey(
        const ValueKey('support-social-whatsappChannel'),
      );
      await reveal(tester, channel);
      await tester.tap(channel);
      await tester.pumpAndSettle();
      expect(launcher.calls, [
        'tel:+97143851115',
        'mailto:info@111group.ae',
        'https://wa.me/97143851115',
        'https://whatsapp.com/channel/example',
      ]);
    },
  );
  testWidgets('keyboard keeps Open ticket reachable', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetViewInsets();
    });
    await open(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('support-open-ticket'));
    await reveal(tester, button);
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Technical support puts ticket actions above contacts and omits location',
    (tester) async {
      await open(tester);
      expect(find.text('Technical support'), findsOneWidget);
      final submit = tester.getBottomLeft(key('support-open-ticket')).dy;
      final call = tester.getTopLeft(key('support-contact-call')).dy;
      expect(submit, lessThan(call));
      expect(find.text('Visit us'), findsNothing);
      expect(key('support-directions'), findsNothing);
      expect(key('support-social-youtube'), findsOneWidget);
    },
  );

  for (final guest in [true, false]) {
    testWidgets('Contact us is public and never loads tickets, guest=$guest', (
      tester,
    ) async {
      late final SupportFixture repo;
      await pumpAuthApp(
        tester,
        route: const ContactUsRoute(),
        language: guest ? LanguageEnum.arabic : LanguageEnum.english,
        theme: guest ? ThemeMode.dark : ThemeMode.light,
        afterInjection: () async {
          repo = await SupportFixture.install();
          if (!guest) {
            await getIt<AuthBloc>().signIn(
              const SessionTokens(accessToken: 'contact-test'),
            );
          }
        },
      );
      expect(find.text(guest ? 'تواصل معنا' : 'Contact us'), findsOneWidget);
      expect(find.byType(SignInScreen), findsNothing);
      expect(key('support-tab-history'), findsNothing);
      expect(key('support-message'), findsNothing);
      expect(key('support-open-ticket'), findsNothing);
      for (final item in [
        'contact-call',
        'contact-email',
        'contact-whatsapp',
        'directions',
        'social-youtube',
      ]) {
        expect(key('support-$item'), findsOneWidget);
      }
      expect(repo.loads, 0);
      expect(tester.takeException(), isNull);
    });
  }
  for (final account in [false, true]) {
    testWidgets(
      'Support opens from ${account ? 'Account' : 'Home'} and Back returns',
      (tester) async {
        await pumpAuthApp(
          tester,
          route: HomeRoute(children: account ? [const AccountRoute()] : null),
          afterInjection: () async {
            await SupportFixture.install();
          },
        );
        final target = find.byKey(
          ValueKey(account ? 'account-row-support' : 'home-shortcut-support'),
        );
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        for (var i = 0; target.evaluate().isEmpty && i < 30; i++) {
          scroll.position.jumpTo(
            (scroll.position.pixels + 300).clamp(
              0,
              scroll.position.maxScrollExtent,
            ),
          );
          await tester.pump();
        }
        await Scrollable.ensureVisible(tester.element(target), alignment: 0);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(SupportScreen), findsOneWidget);
        final back = find.byKey(const ValueKey('support-back'));
        await reveal(tester, back);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.byType(SupportScreen), findsNothing);
        expect(target, findsOneWidget);
        if (account) {
          await tap(tester, 'account-row-contact');
          expect(find.text('Contact us'), findsOneWidget);
          expect(key('support-contact-call'), findsOneWidget);
          expect(key('support-directions'), findsOneWidget);
          expect(key('support-tab-history'), findsNothing);
          await tap(tester, 'contact-us-back');
          expect(target, findsOneWidget);
        }
      },
    );
  }
  testWidgets(
    'sign-out during submission ignores its late response and unlocks the cleared form',
    (tester) async {
      final repo = _DelayedSupport();
      await open(tester, fixture: repo);
      await fill(tester);
      final button = find.byKey(const ValueKey('support-open-ticket'));
      await reveal(tester, button);
      tester.widget<BaseElevatedButton>(button).onPressed!();
      await tester.pump();
      expect(repo.submissions, 1);
      await getIt<AuthBloc>().signOut();
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(message()).controller.text, '');
      expect(tester.widget<BaseElevatedButton>(button).loading, isFalse);
      repo.response.complete(Right(repo.tickets.first));
      await tester.pumpAndSettle();
      expect(find.text('Your support ticket has been opened.'), findsNothing);
      expect(find.text('My tickets (3)'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  test('external links validate configuration and launcher failures', () async {
    final launcher = _Launcher();
    final actions = SupportContactActions(
      SupportContactConfig.configured(
        links: {
          SupportContact.whatsapp: Uri.parse('https://wa.me/971500000000'),
        },
      ),
      launcher,
    );
    expect(
      await actions.open(SupportContact.whatsapp),
      SupportLinkResult.opened,
    );
    expect(launcher.calls.single, 'https://wa.me/971500000000');
    launcher.result = false;
    expect(await actions.open(SupportContact.email), SupportLinkResult.failed);
    expect(
      await actions.open(SupportContact.instagram),
      SupportLinkResult.notConfigured,
    );
    final invalid = SupportContactActions(
      SupportContactConfig.configured(
        links: {SupportContact.x: Uri.parse('file:///private/test')},
      ),
      launcher,
    );
    expect(await invalid.open(SupportContact.x), SupportLinkResult.failed);
  });
}
