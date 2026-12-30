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
    if (o.path.endsWith('/screenshot') && overrideBody == null) {
      return ResponseBody.fromBytes([137, 80, 78, 71, 13, 10, 26, 10], 200);
    }
    final list = o.method == 'GET' && o.path == 'mobile/support/tickets';
    return ResponseBody.fromString(
      jsonEncode(
        overrideBody ?? (list ? page([ticket()]) : {'data': ticket()}),
      ),
      o.method == 'POST' && status == 200 ? 201 : status,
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
