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
  'id': 42, 'ticket_number': 'CT-20261221-ABC123',
  'name': 'Angel Test', 'message': '[Topic: Technical issue]\nUpload fails.',
  'comment': null, 'status': 'open',
  'comments': [comment()],
  // User fields must never become part of the display model.
  'user': {'name': 'Angel', 'otp': 'opaque-fixture-secret'},
};
Map<String, dynamic> comment() => {
  'id': 7,
  'contact_us_ticket_id': 42,
  'comment': 'We are checking this.',
  'user': {
    'name': 'Support',
    'otp': 'opaque-fixture-secret',
    'pin': 'not-retained',
  },
};

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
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
    if (!started.isCompleted) started.complete();
    if (pending != null) await pending!.future;
    final data = o.path.endsWith('/comments')
        ? [comment()]
        : o.method == 'GET' && o.path == 'contact-us/tickets'
        ? [ticket()]
        : ticket();
    return ResponseBody.fromString(
      jsonEncode(
        overrideBody ??
            {
              'message': o.method == 'POST'
                  ? 'Ticket created successfully.'
                  : '',
              'data': data,
            },
      ),
      status,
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
  test(
    'ticket preview uses the newest dated reply and ignores a blank staff note',
    () {
      final item = SupportTicketModel.ticket({
        ...ticket(),
        'subject': 'Upload issue',
        'comment': ' ',
        'comments': [
          {...comment(), 'created_at': '2026-12-21T10:05:00Z'},
          {...comment(), 'id': 8, 'created_at': '2026-12-21T09:12:00Z'},
        ],
      });
      expect(item.subject, 'Upload issue');
      expect(item.latestReply?.id, '7');
      expect(item.staffNote, isNull);
      expect(SupportTicketModel.ticket(ticket()).subject, isNull);
    },
  );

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
      SupportRemoteDataSource(dio, _Config()),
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
        await repo.getTicket('CT-20261221-ABC123'),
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
    'all four client endpoints use exact route bindings and saved Bearer, no cookies',
    () async {
      expect((await repo.getTickets()).isRight(), isTrue);
      final detail = (await repo.getTicket(
        'CT-20261221-ABC123',
      )).getOrElse(() => fail('detail'));
      expect(detail.comments.single.message, 'We are checking this.');
      expect((await repo.createTicket(input)).isRight(), isTrue);
      expect(adapter.requests.map((o) => '${o.method} ${o.path}'), [
        'GET contact-us/tickets',
        'GET contact-us/tickets/CT-20261221-ABC123',
        'GET contact-us/tickets/42/comments',
        'POST contact-us/tickets',
      ]);
      expect(adapter.requests.last.data, {
        'name': 'Angel Test',
        'message': '[Topic: Technical issue]\nUpload fails.',
      });
      expect(account.loads, 3);
      for (final o in adapter.requests) {
        expect(o.headers['Authorization'], 'Bearer ticket-fixture-session');
        expect(o.headers['Accept'], 'application/json');
        expect(o.headers['Cookie'], isNull);
        expect(o.headers['X-XSRF-TOKEN'], isNull);
        expect(o.queryParameters, isEmpty);
      }
    },
  );
  test(
    'missing dates/topics stay absent; staff user secrets are not display fields',
    () {
      final raw = ticket()..['message'] = 'Plain request from web';
      final result = SupportTicketModel.ticket(raw);
      expect(result.createdAt, isNull);
      expect(result.topic, isNull);
      expect(result.comments.single.author, 'Support');
      (raw['comments'] as List).clear();
      expect(result.comments, hasLength(1));
      expect(() => result.comments.clear(), throwsUnsupportedError);
    },
  );
  for (final status in ['open', 'in progress', 'resolved']) {
    test('maps documented status $status', () {
      expect(
        SupportTicketModel.ticket(ticket()..['status'] = status).status,
        SupportTicketStatus.values[[
          'open',
          'in progress',
          'resolved',
        ].indexOf(status)],
      );
    });
  }
  test('empty list is a confirmed success', () async {
    adapter.overrideBody = {'message': '', 'data': []};
    expect((await repo.getTickets()).getOrElse(() => fail('list')), isEmpty);
  });
  test('guests cannot call list, detail or create', () async {
    await auth.signOut();
    expect((await repo.getTickets()).isLeft(), isTrue);
    expect((await repo.getTicket('CT-20261221-ABC123')).isLeft(), isTrue);
    expect((await repo.createTicket(input)).isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
    expect(account.loads, 0);
  });
  for (final reference in [
    '42',
    '',
    '../profile',
    'CT-20261221-ABC123/comments',
  ]) {
    test('rejects invalid detail reference $reference before HTTP', () async {
      expect((await repo.getTicket(reference)).isLeft(), isTrue);
      expect(adapter.requests, isEmpty);
    });
  }
  for (final message in ['', '  ', List.filled(4961, 'x').join()]) {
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
      expect(repo.supportsAttachments, isFalse);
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
  for (final status in [400, 401, 403, 404, 422, 429, 500]) {
    test(
      'handles HTTP $status without fabricating a ticket or retrying create',
      () async {
        adapter.status = status;
        adapter.overrideBody = {
          'message': 'fixture failure',
          'errors': status == 422
              ? {
                  'message': ['Too long.'],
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
            expect(error.fieldErrors['message'], ['Too long.']);
          }
        }, (_) => fail('Expected error'));
        expect(
          auth.state,
          status == 401 ? AuthStatus.unauthenticated : AuthStatus.authenticated,
        );
      },
    );
  }
  for (final raw in [
    null,
    {},
    {'message': 'ok', 'data': {}},
    {
      'message': 'ok',
      'data': [ticket(), ticket()],
    },
    {'message': 'ok', 'data': null},
    {
      'message': 'ok',
      'data': [ticket()..['status'] = 'closed'],
    },
    {
      'message': 'ok',
      'data': [ticket()..['created_at'] = 'bad-date'],
    },
    {
      'message': 'ok',
      'data': [
        ticket()..['comments'] = [comment()..['contact_us_ticket_id'] = 99],
      ],
    },
    {
      'message': 'ok',
      'data': [ticket()..['ticket_number'] = 'wrong'],
    },
    {
      'message': 'ok',
      'data': [ticket()],
      'errors': 'business error',
    },
  ]) {
    test('malformed list response rejected ${raw.toString().length}', () async {
      adapter.overrideBody = raw ?? {'message': 'ok', 'data': null};
      expect((await repo.getTickets()).isLeft(), isTrue);
    });
  }
  test('mismatched detail number never fetches unrelated comments', () async {
    adapter.overrideBody = {
      'message': '',
      'data': ticket()..['ticket_number'] = 'CT-20261221-XYZ789',
    };
    expect((await repo.getTicket('CT-20261221-ABC123')).isLeft(), isTrue);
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
  test('session change during detail stops comments request', () async {
    adapter.pending = Completer<void>();
    final request = repo.getTicket('CT-20261221-ABC123');
    await adapter.started.future;
    await auth.signOut();
    adapter.pending!.complete();
    expect((await request).isLeft(), isTrue);
    expect(adapter.requests, hasLength(1));
  });
}
