import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/support/data/datasources/support_remote_datasource.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'package:one11_group/features/support/data/models/support_ticket_model.dart';
import 'package:one11_group/features/support/data/repositories/support_repository_impl.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/injectable_module.dart';
import '../integration_test/fixtures/account_fixture.dart';

class _Config implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

class _Module extends InjectableModule {}

Map<String, dynamic> ticket() => {
  'id': 42,
  'user_id': 101,
  'topic': 'technical_issue',
  'source': 'mobile',
  'status': 'open',
  'body': 'Upload fails.',
  'has_screenshot': false,
};
Map<String, dynamic> page(List<dynamic> tickets) => {
  'current_page': 1,
  'last_page': 1,
  'total': tickets.length,
  'data': tickets,
};

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final uploads = <List<int>>[];
  final started = Completer<void>();
  int status = 200;
  Object? overrideBody;
  Completer<void>? pending;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    if (o.data is FormData) {
      uploads.add(await stream!.expand<int>((chunk) => chunk).toList());
    }
    if (!started.isCompleted) started.complete();
    if (pending != null) await pending!.future;
    if (o.path.endsWith('/attachment') && overrideBody == null) {
      return ResponseBody.fromBytes([37, 80, 68, 70, 45], 200);
    }
    if (o.path.endsWith('/screenshot') && overrideBody == null) {
      return ResponseBody.fromBytes([137, 80, 78, 71, 13, 10, 26, 10], 200);
    }
    final list = o.method == 'GET' && o.path == 'mobile/support/tickets';
    return ResponseBody.fromString(
      jsonEncode(
        overrideBody ?? (list ? page([ticket()]) : {'data': ticket()}),
      ),
      o.method == 'POST' && !o.path.endsWith('/read') && status == 200
          ? 201
          : status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        'set-cookie': [
          'XSRF-TOKEN=fixture; Path=/',
          'laravel_session=fixture; Path=/',
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Dio dio;
  late _Adapter adapter;
  late AuthBloc auth;
  late TokenStorage storage;
  late AccountDesignFixture account;
  late SupportRepositoryImpl repo;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    auth = AuthBloc(storage: storage);
    await auth.signIn(
      const SessionTokens(accessToken: 'ticket-fixture-session'),
    );
    adapter = _Adapter();
    dio = _Module().dio(
      _Config(),
      AppSettings(await SharedPreferences.getInstance()),
      storage,
      auth,
    )..httpClientAdapter = adapter;
    account = AccountDesignFixture();
    repo = SupportRepositoryImpl(
      SupportRemoteDataSourceImpl(dio, _Config()),
      auth,
      account,
    );
  });
  tearDown(() async {
    dio.close(force: true);
    await auth.close();
  });

  const input = SupportTicketInput(
    topic: SupportTopic.technicalIssue,
    message: ' Upload fails. ',
  );

  test(
    'reauthentication rejects disallowed ticket reads and writes before HTTP',
    () async {
      expect((await repo.getTickets()).isRight(), isTrue);
      await auth.signOut();
      account.overview = const AccountOverview(
        name: 'Other',
        email: '',
        roles: {'HR'},
      );
      await auth.signIn(const SessionTokens(accessToken: 'second-session'));
      for (final result in [
        await repo.getTickets(),
        await repo.getTicket('42'),
        await repo.createTicket(input),
      ]) {
        result.fold(
          (f) =>
              expect((f as ServerFailure).errorCode, ServerErrorCode.forbidden),
          (_) => fail('Unauthorized access'),
        );
      }
      expect(adapter.requests, hasLength(1));
      account.overview = const AccountOverview(
        userId: 101,
        name: 'Partner',
        email: '',
        roles: {'PartnerAdmin'},
      );
      expect((await repo.getTickets()).isRight(), isTrue);
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer second-session',
      );
    },
  );

  test(
    'mobile list, detail, create and screenshot use owned routes and saved Bearer',
    () async {
      final list = (await repo.getTickets()).getOrElse(() => fail('list'));
      expect(list.total, 1);
      final detail = (await repo.getTicket(
        '42',
      )).getOrElse(() => fail('detail'));
      expect(detail.message, 'Upload fails.');
      expect(detail.reference, '42');
      expect((await repo.createTicket(input)).isRight(), isTrue);
      expect((await repo.getScreenshot('42')).isRight(), isTrue);
      expect(adapter.requests.map((o) => '${o.method} ${o.path}'), [
        'GET mobile/support/tickets',
        'GET mobile/support/tickets/42',
        'POST mobile/support/tickets',
        'GET mobile/support/tickets/42/screenshot',
      ]);
      expect(adapter.requests.first.queryParameters, {
        'page': 1,
        'per_page': 20,
      });
      expect(adapter.requests[2].data, {
        'topic': 'technical_issue',
        'body': 'Upload fails.',
      });
      expect(account.loads, 4);
      for (final o in adapter.requests) {
        expect(o.headers['Authorization'], 'Bearer ticket-fixture-session');
        expect(o.followRedirects, isFalse);
        expect(o.headers['Cookie'], isNull);
        expect(o.headers['X-XSRF-TOKEN'], isNull);
      }
    },
  );
  test(
    'live ticket display uses the profile and screenshot metadata without inventing a reply',
    () async {
      adapter.overrideBody = {
        'data': {
          ...ticket(),
          'has_screenshot': true,
          'screenshot_name': 'folder/proof.png',
          'attachment_url': 'https://example.invalid/private.png',
        },
      };
      final detail = (await repo.getTicket(
        '42',
      )).getOrElse(() => fail('detail'));
      expect(detail.authorName, account.overview.name);
      expect(detail.displayReference, 'T-42');
      expect(detail.screenshotName, 'proof.png');
      expect(detail.screenshotBytes, isNull);
      expect(detail.subject, isNull);
      expect(detail.comments, isEmpty);
      expect(detail.hasNewReply, isFalse);
      expect(adapter.requests.single.path, 'mobile/support/tickets/42');
    },
  );

  test(
    'multipart sends only the topic, body and selected screenshot',
    () async {
      final image = SupportScreenshot(
        name: 'photo.webp',
        bytes: Uint8List.fromList([82, 73, 70, 70, 4, 0, 0, 0, 87, 69, 66, 80]),
      );
      adapter.overrideBody = {'data': ticket()..['has_screenshot'] = true};
      final created = (await repo.createTicket(
        input,
        screenshot: image,
      )).getOrElse(() => fail('upload'));
      expect(created.hasScreenshot, isTrue);
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/api/mobile/support/tickets');
      expect(request.headers['Authorization'], 'Bearer ticket-fixture-session');
      final form = request.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'topic': 'technical_issue',
        'body': 'Upload fails.',
      });
      expect(form.files.single.key, 'screenshot');
      expect(form.files.single.value.filename, image.name);
      expect(form.files.single.value.contentType.toString(), 'image/webp');
      expect(request.contentType, startsWith('multipart/form-data'));
      expect(request.contentType, contains('boundary=${form.boundary}'));
      final parts = latin1
          .decode(adapter.uploads.single)
          .split('--${form.boundary}');
      expect(parts, hasLength(5));
      expect(parts[1], contains('name="topic"\r\n\r\ntechnical_issue\r\n'));
      expect(parts[2], contains('name="body"\r\n\r\nUpload fails.\r\n'));
      expect(parts[3], contains('name="screenshot"; filename="photo.webp"'));
      expect(parts[3], endsWith('\r\n\r\n${latin1.decode(image.bytes)}\r\n'));
      expect(parts.last, startsWith('--'));
    },
  );
  test(
    'screenshot names match the image bytes and never include a path',
    () async {
      for (final entry in {
        'shot.jpg': 'shot.jpg',
        'shot.JPG': 'shot.JPG',
        'folder/shot.jpg': 'screenshot.jpeg',
        'shot.png': 'screenshot.jpeg',
        'shot\r\n.jpg': 'screenshot.jpeg',
      }.entries) {
        final image = SupportScreenshot(
          name: entry.key,
          bytes: Uint8List.fromList([255, 216, 255, 224]),
        );
        expect(
          (await repo.createTicket(input, screenshot: image)).isRight(),
          isTrue,
        );
        final form = adapter.requests.last.data as FormData;
        expect(form.files.single.value.filename, entry.value);
        expect(form.files.single.value.contentType.toString(), 'image/jpeg');
      }
    },
  );
  test('503 leaves the same image usable for a manual retry only', () async {
    final image = SupportScreenshot(
      name: 'report.png',
      bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
    );
    adapter.status = 503;
    adapter.overrideBody = {
      'message': 'Screenshot upload failed. Please try again.',
    };
    final result = await repo.createTicket(input, screenshot: image);
    result.fold(
      (f) => expect((f as ServerFailure).statusCode, 503),
      (_) => fail('503'),
    );
    expect(adapter.requests, hasLength(1));
    adapter.status = 200;
    adapter.overrideBody = {'data': ticket()..['has_screenshot'] = true};
    expect(
      (await repo.createTicket(input, screenshot: image)).isRight(),
      isTrue,
    );
    expect(adapter.requests, hasLength(2));
    expect(
      adapter.requests.first.data,
      isNot(same(adapter.requests.last.data)),
    );
    for (final upload in adapter.uploads) {
      expect(latin1.decode(upload), contains('filename="report.png"'));
      expect(latin1.decode(upload), contains(latin1.decode(image.bytes)));
    }
  });
  test(
    'all topics map without a prefix and reject non-mobile or unrelated tickets',
    () {
      for (final topic in SupportTopic.values) {
        final model = SupportTicketModel.ticket(
          ticket()..['topic'] = topic.wire,
          owner: 101,
        );
        expect(model.topic, topic);
        expect(model.message, 'Upload fails.');
      }
      for (final invalid in [
        ticket()..['source'] = 'web',
        ticket()..['user_id'] = 3,
        ticket()..['deleted_at'] = 'today',
      ]) {
        expect(
          () => SupportTicketModel.ticket(invalid, owner: 101),
          throwsFormatException,
        );
      }
    },
  );
  for (final (i, status) in [
    'open',
    'in_progress',
    'resolved',
    'closed',
  ].indexed) {
    test('maps mobile status $status', () {
      expect(
        SupportTicketModel.ticket(
          ticket()..['status'] = status,
          owner: 101,
        ).status,
        SupportTicketStatus.values[i],
      );
    });
  }
  final fileData = {
    'name': 'guide.pdf',
    'size': 5,
    'mime_type': 'application/pdf',
    'url': 'https://example.invalid/private',
  };
  final supportMessage = {
    'id': 25,
    'sender_name': '111 Group Support',
    'sender_type': 'support',
    'created_at': '2026-12-31T09:00:00Z',
    'body': 'Use this guide.',
    'attachment': fileData,
  };

  test('subject is trimmed on JSON and multipart creation', () async {
    const fields = SupportTicketInput(
      topic: SupportTopic.other,
      subject: '  Test subject  ',
      message: 'Test details',
    );
    await repo.createTicket(fields);
    expect(adapter.requests.single.data, {
      'subject': 'Test subject',
      'topic': 'other',
      'body': 'Test details',
    });
    await repo.createTicket(
      fields,
      screenshot: SupportScreenshot(
        name: 'test.jpg',
        bytes: Uint8List.fromList([255, 216, 255]),
      ),
    );
    final form = adapter.requests.last.data as FormData;
    expect(Map.fromEntries(form.fields), adapter.requests.first.data);
    expect(form.files.single.key, 'screenshot');
  });
  test(
    'message order, read state, last activity and download use owned endpoints',
    () async {
      final item = {
        ...ticket(),
        'subject': 'Upload',
        'status': 'resolved',
        'status_label': 'answered',
        'can_reply': true,
        'unread_count': 1,
        'has_new_reply': true,
        'has_screenshot': true,
        'last_message': supportMessage,
        'messages': [
          {
            'id': 24,
            'sender_type': 'client',
            'body': 'Upload fails.',
            'attachment': {
              'name': 'image.png',
              'size': 128,
              'mime_type': 'image/png',
            },
          },
          supportMessage,
        ],
      };
      adapter.overrideBody = page([item]);
      final list = (await repo.getTickets()).getOrElse(() => fail('list'));
      expect(list.tickets.single.latestReply?.author, '111 Group Support');
      expect(
        list.tickets.single.latestReply?.createdAt,
        DateTime.utc(2026, 12, 31, 9),
      );
      expect(list.tickets.single.hasNewReply, isTrue);
      adapter.overrideBody = {'data': item};
      final t = (await repo.getTicket('42')).getOrElse(() => fail('detail'));
      expect(t.status, SupportTicketStatus.answered);
      expect(t.subject, 'Upload');
      expect(t.canReply, isTrue);
      expect(t.unreadCount, 1);
      expect(t.screenshotName, 'image.png');
      expect(t.initialAttachment?.messageId, '24');
      expect(t.comments.single.message, 'Use this guide.');
      expect(t.comments.single.mine, isFalse);
      expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
      adapter.overrideBody = {
        'data': {'has_new_reply': false, 'unread_count': 0},
      };
      expect((await repo.markRead('42')).getOrElse(() => false), isTrue);
      expect(adapter.requests.last.method, 'POST');
      expect(adapter.requests.last.path, 'mobile/support/tickets/42/read');
      adapter.overrideBody = null;
      final bytes = (await repo.attachment(
        t.id,
        t.comments.single.attachment!,
      )).getOrElse(() => fail('download'));
      expect(bytes, [37, 80, 68, 70, 45]);
      expect(
        adapter.requests.last.path,
        'mobile/support/tickets/42/messages/25/attachment',
      );
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer ticket-fixture-session',
      );
      expect(adapter.requests.last.followRedirects, isFalse);
    },
  );

  for (final file in [false, true]) {
    test('client reply reopens Answered, multipart with file=$file', () async {
      final item = SupportTicketModel.ticket({
        ...ticket(),
        'status_label': 'answered',
        'can_reply': true,
      }, owner: 101);
      adapter.overrideBody = {
        'data': {
          'id': 26,
          'sender_type': 'client',
          'body': 'Thank you!',
          if (file) 'attachment': fileData,
        },
        'ticket': {'id': 42, 'status_label': 'open', 'can_reply': true},
      };
      final result = (await repo.reply(
        item,
        ' Thank you! ',
        attachment: file
            ? SupportReplyFile(
                'guide.pdf',
                Uint8List.fromList([37, 80, 68, 70, 45]),
              )
            : null,
      )).getOrElse(() => fail('send'));
      expect(result.comments.single.mine, isTrue);
      expect(result.status, SupportTicketStatus.open);
      expect(
        result.comments.single.attachment?.name,
        file ? 'guide.pdf' : null,
      );
      final request = adapter.requests.single;
      expect(request.path, 'mobile/support/tickets/42/messages');
      expect(request.method, 'POST');
      final form = request.data as FormData;
      expect(Map.fromEntries(form.fields), {'body': 'Thank you!'});
      if (file) {
        expect(form.files.single.key, 'attachment');
        expect(
          form.files.single.value.contentType.toString(),
          'application/pdf',
        );
      } else {
        expect(form.files, isEmpty);
      }
    });
  }
  test(
    'screenshot-only multipart omits body and handles a null response body',
    () async {
      final current = SupportTicketModel.ticket(ticket(), owner: 101);
      final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 1]);
      final comment = {
        'id': 26,
        'sender_type': 'client',
        'body': null,
        'attachment': {
          'name': 'screenshot.png',
          'size': png.length,
          'mime_type': 'image/png',
        },
      };
      adapter.overrideBody = {
        'data': comment,
        'ticket': {'id': 42, 'status_label': 'open', 'can_reply': true},
      };
      final sent = (await repo.reply(
        current,
        '  ',
        attachment: SupportReplyFile('screenshot.png', png),
      )).getOrElse(() => fail('screenshot-only reply'));
      final form = adapter.requests.single.data as FormData;
      expect(form.fields, isEmpty);
      expect(form.files.single.key, 'attachment');
      expect(form.files.single.value.filename, 'screenshot.png');
      expect(form.files.single.value.contentType.toString(), 'image/png');
      expect(sent.comments.single.attachment!.name, 'screenshot.png');
      expect(sent.comments.single.message, isEmpty);
      final refreshed = SupportTicketModel.ticket({
        ...ticket(),
        'last_message': comment,
        'messages': [comment],
      }, owner: 101);
      expect(refreshed.latestReply!.attachment!.name, 'screenshot.png');
      expect(refreshed.comments.single.message, isEmpty);
    },
  );

  test(
    'closed, invalid, empty and non-replyable submissions stay local',
    () async {
      final current = SupportTicketModel.ticket(ticket(), owner: 101);
      for (final data in [
        {...ticket(), 'can_reply': false},
        {...ticket(), 'status_label': 'closed', 'can_reply': true},
        {...ticket(), 'status': 'closed', 'status_label': 'open'},
      ]) {
        final denied = SupportTicketModel.ticket(data, owner: 101);
        expect(denied.canReply, isFalse);
        expect((await repo.reply(denied, 'Test')).isLeft(), isTrue);
      }
      expect((await repo.reply(current, '  ')).isLeft(), isTrue);
      expect(
        (await repo.reply(
          current,
          'Test',
          attachment: SupportReplyFile('bad.pdf', Uint8List(6)),
        )).isLeft(),
        isTrue,
      );
      expect((await repo.markRead('../42')).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    },
  );

  test(
    'reply errors are returned once, including closure while typing',
    () async {
      final current = SupportTicketModel.ticket(ticket(), owner: 101);
      for (final status in [409, 422, 503]) {
        adapter.status = status;
        adapter.overrideBody = {'message': 'Test error'};
        final result = await repo.reply(current, 'Test');
        expect(
          result.fold((f) => (f as ServerFailure).statusCode, (_) => 0),
          status,
        );
      }
      expect(adapter.requests, hasLength(3));
    },
  );
  test('empty list is a confirmed success', () async {
    adapter.overrideBody = page([]);
    expect(
      (await repo.getTickets()).getOrElse(() => fail('list')).tickets,
      isEmpty,
    );
  });
  test('pagination uses server total and requests only one page', () async {
    adapter.overrideBody = {
      ...page([ticket()]),
      'current_page': 2,
      'last_page': 3,
      'total': 50,
    };
    final next = (await repo.getTickets(page: 2)).getOrElse(() => fail('page'));
    expect(next.hasMore, isTrue);
    expect(next.total, 50);
    expect(adapter.requests.single.queryParameters['page'], 2);
  });
  test('guests cannot call list, detail or create', () async {
    await auth.signOut();
    expect((await repo.getTickets()).isLeft(), isTrue);
    expect((await repo.getTicket('42')).isLeft(), isTrue);
    expect((await repo.createTicket(input)).isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
    expect(account.loads, 0);
  });
  for (final reference in [
    '0',
    '',
    '../profile',
    'CT-20261221-ABC123/comments',
  ]) {
    test('rejects invalid detail reference $reference before HTTP', () async {
      expect((await repo.getTicket(reference)).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    });
  }
  for (final message in ['', '  ', List.filled(10001, 'x').join()]) {
    test(
      'invalid message (${message.length}) makes no profile or create request',
      () async {
        expect(
          (await repo.createTicket(
            SupportTicketInput(topic: SupportTopic.other, message: message),
          )).isLeft(),
          isTrue,
        );
        expect(account.loads, 0);
        expect(adapter.requests, isEmpty);
      },
    );
  }
  test(
    'rejects unsupported screenshot instead of silently discarding it',
    () async {
      expect(repo.supportsAttachments, isTrue);
      expect(
        (await repo.createTicket(
          input,
          screenshot: SupportScreenshot(
            name: 'fixture.png',
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        )).isLeft(),
        isTrue,
      );
      expect(adapter.requests, isEmpty);
    },
  );
  test('profile failure blocks ticket creation', () async {
    account.loadFailure = const ServerFailure(
      errorCode: ServerErrorCode.forbidden,
    );
    expect((await repo.createTicket(input)).isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
  });
  for (final status in [400, 401, 403, 404, 422, 429, 500, 503]) {
    test(
      'handles HTTP $status without fabricating a ticket or retrying create',
      () async {
        adapter.status = status;
        adapter.overrideBody = {
          'message': 'fixture failure',
          'errors': status == 422
              ? {
                  'body': ['Too long.'],
                }
              : null,
        };
        final result = await repo.createTicket(input);
        expect(result.isLeft(), isTrue);
        expect(adapter.requests, hasLength(1));
        result.fold((f) {
          final error = f as ServerFailure;
          expect(error.statusCode, status);
          if (status == 500) expect(error.message, isNull);
          if (status == 422) {
            expect(error.fieldErrors['body'], ['Too long.']);
          }
        }, (_) => fail('Expected error'));
        expect(
          auth.state,
          status == 401 ? AuthStatus.unauthenticated : AuthStatus.authenticated,
        );
      },
    );
  }
  for (final (index, raw) in [
    {'data': []},
    page([ticket(), ticket()]),
    page([ticket()..['status'] = 'unexpected']),
    page([ticket()..['created_at'] = 'bad-date']),
    page([ticket()..['topic'] = 'unknown']),
    {
      ...page([ticket()]),
      'errors': 'business error',
    },
    page([ticket()..['id'] = 0]),
  ].indexed) {
    test('invalid list rejected $index', () async {
      adapter.overrideBody = raw;
      expect((await repo.getTickets()).isLeft(), isTrue);
    });
  }
  test(
    'T-62 is a display reference only and does not replace the numeric API ID',
    () async {
      final item = SupportTicketModel.ticket({
        ...ticket(),
        'id': 62,
      }, owner: 101);
      expect(item.reference, '62');
      expect(item.displayReference, 'T-62');
      for (final wrong in ['T-62', '#T-62', '0', '62/other']) {
        expect((await repo.getTicket(wrong)).isLeft(), isTrue);
        expect((await repo.markRead(wrong)).isLeft(), isTrue);
      }
      expect(adapter.requests, isEmpty);
      adapter.overrideBody = {
        'data': {...ticket(), 'id': 62},
      };
      expect((await repo.getTicket(item.reference)).isRight(), isTrue);
      expect(adapter.requests.single.path, 'mobile/support/tickets/62');
    },
  );

  test(
    'wrong ticket IDs in replies, history and read receipts are rejected',
    () async {
      final current = SupportTicketModel.ticket(ticket(), owner: 101);
      final message = {'id': 5, 'sender_type': 'client', 'body': 'Test'};
      adapter.overrideBody = {
        'data': {
          ...ticket(),
          'messages': [
            {...message, 'ticket_id': 43},
          ],
        },
      };
      expect((await repo.getTicket(current.reference)).isLeft(), isTrue);
      adapter.overrideBody = {
        'data': message,
        'ticket': {'id': 43, 'status_label': 'open'},
      };
      expect((await repo.reply(current, 'Test')).isLeft(), isTrue);
      adapter.overrideBody = {
        'data': {'id': 43, 'unread_count': 0, 'has_new_reply': false},
      };
      expect((await repo.markRead(current.id)).isLeft(), isTrue);
      expect(adapter.requests.length, 3);
    },
  );

  test(
    'same ticket reply received after sign-out cannot appear in a new session',
    () async {
      final current = SupportTicketModel.ticket(ticket(), owner: 101);
      adapter.overrideBody = {
        'data': {'id': 5, 'sender_type': 'client', 'body': 'Test'},
        'ticket': {'id': 42, 'status_label': 'open'},
      };
      adapter.pending = Completer<void>();
      final request = repo.reply(current, 'Test');
      await adapter.started.future;
      await auth.signOut();
      await auth.signIn(
        const SessionTokens(accessToken: 'replacement-test-session'),
      );
      adapter.pending!.complete();
      expect((await request).isLeft(), isTrue);
      expect(adapter.requests, hasLength(1));
    },
  );

  test('mismatched detail ID fails', () async {
    adapter.overrideBody = {'data': ticket()..['id'] = 12};
    expect((await repo.getTicket('42')).isLeft(), isTrue);
    expect(adapter.requests, hasLength(1));
  });
  test(
    'new session ignores delayed old list and does not clear new token',
    () async {
      adapter.pending = Completer<void>();
      final request = repo.getTickets();
      await adapter.started.future;
      await auth.signIn(const SessionTokens(accessToken: 'new-ticket-session'));
      adapter.pending!.complete();
      final result = await request;
      expect(result.isLeft(), isTrue);
      expect((await storage.read())!.accessToken, 'new-ticket-session');
    },
  );
  test('session change during detail discards the ticket', () async {
    adapter.pending = Completer<void>();
    final request = repo.getTicket('42');
    await adapter.started.future;
    await auth.signOut();
    adapter.pending!.complete();
    expect((await request).isLeft(), isTrue);
    expect(adapter.requests, hasLength(1));
  });
}
