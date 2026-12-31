import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/support/data/datasources/support_remote_datasource.dart';
import 'package:one11_group/features/support/data/repositories/support_repository_impl.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'package:one11_group/injectable_module.dart';
import 'package:one11_group/injection.dart';
import 'account_fixture.dart';

class _Config implements Configuration {
  @override
  String get baseUrl => 'https://tickets-fixture.invalid/api/';
}

class _Module extends InjectableModule {}

class _Tokens extends TokenStorage {
  _Tokens() : super(const FlutterSecureStorage());
  @override
  Future<SessionTokens?> read() async =>
      const SessionTokens(accessToken: 'integration-test-only');
}

/// Generated Retrofit clients and production repository; no live HTTP or email.
class SupportBackendFixture implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final tickets = <Map<String, dynamic>>[];
  late final Dio dio;
  static Future<SupportBackendFixture> install() async {
    final fixture = SupportBackendFixture();
    fixture.dio = _Module().dio(
      _Config(),
      getIt<AppSettings>(),
      _Tokens(),
      getIt<AuthBloc>(),
    )..httpClientAdapter = fixture;
    await getIt.unregister<SupportRepository>();
    getIt.registerSingleton<SupportRepository>(
      SupportRepositoryImpl(
        SupportRemoteDataSourceImpl(fixture.dio, _Config()),
        getIt<AuthBloc>(),
        AccountDesignFixture(),
      ),
    );
    return fixture;
  }

  static const _route = 'mobile/support/tickets';
  static const reference = 1042;
  int reads = 0, replies = 0;
  static Map<String, dynamic> _message(
    int id,
    String text, {
    bool staff = false,
  }) => {
    'id': id,
    'sender_type': staff ? 'support' : 'client',
    'sender_name': staff ? '111 Group Support' : 'Client',
    'body': text,
    'created_at': DateTime.now()
        .subtract(Duration(minutes: 30 - id))
        .toUtc()
        .toIso8601String(),
  };

  void addHistory() {
    for (final (id, topic, subject, body, reply, closed) in [
      (
        1037,
        'payments',
        'Payment shows as overdue',
        'Please check my receipt.',
        "We've received your receipt and updated the status.",
        false,
      ),
      (
        1029,
        'my_application',
        'Change appointment date',
        'Can I reschedule?',
        'Thank you, that works for me.',
        true,
      ),
    ]) {
      final date = DateTime.now()
          .subtract(Duration(days: closed ? 43 : 29))
          .toUtc()
          .toIso8601String();
      final first = _message(1, body)..['created_at'] = date;
      final last = _message(2, reply, staff: !closed)..['created_at'] = date;
      tickets.insert(0, {
        'id': id,
        'user_id': 101,
        'source': 'mobile',
        'topic': topic,
        'body': body,
        'subject': subject,
        'created_at': date,
        'status': closed ? 'closed' : 'resolved',
        'status_label': closed ? 'closed' : 'answered',
        'can_reply': !closed,
        'unread_count': 0,
        'has_new_reply': false,
        'messages': [first, last],
        'last_message': last,
      });
    }
  }

  void answer({bool keepOpen = false}) {
    final ticket = tickets.singleWhere((item) => item['id'] == reference);
    final response = _message(
      12,
      'Could you try again with a JPG under 25 MB?',
      staff: true,
    );
    (ticket['messages'] as List).add(response);
    ticket.addAll({
      'status': keepOpen ? 'in_progress' : 'resolved',
      'status_label': keepOpen ? 'open' : 'answered',
      'can_reply': true,
      'unread_count': 1,
      'has_new_reply': true,
      'last_message': response,
    });
  }

  void closeTicket() {
    tickets.singleWhere((item) => item['id'] == reference).addAll({
      'status': 'closed',
      'status_label': 'closed',
      'can_reply': false,
    });
  }

  ResponseBody _json(Map<String, dynamic> data, {int status = 200}) =>
      ResponseBody.fromString(
        jsonEncode(data),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(request);
    final path = request.path;
    if (request.method == 'GET' && path == _route) {
      return _json({
        'current_page': 1,
        'last_page': 1,
        'per_page': 20,
        'total': tickets.length,
        'data': tickets.reversed
            .map((t) => Map.of(t)..remove('messages'))
            .toList(),
      });
    }
    if (request.method == 'POST' && path == _route) {
      final data = request.data;
      final input = data is FormData
          ? Map.fromEntries(data.fields)
          : data as Map;
      final first = _message(11, input['body'] as String);
      if (data is FormData) {
        await stream?.drain<void>();
        final file = data.files.single;
        if (file.key != 'screenshot') throw StateError('Wrong upload field');
        first['attachment'] = {
          'name': file.value.filename,
          'size': file.value.length,
          'mime_type': file.value.contentType.toString(),
        };
      }
      tickets.add({
        'id': reference + tickets.length,
        'source': 'mobile',
        'user_id': 101,
        'topic': input['topic'],
        'subject': input['subject'] ?? input['body'],
        'body': input['body'],
        'status': 'open',
        'status_label': 'open',
        'can_reply': true,
        'created_at': first['created_at'],
        'has_screenshot': first['attachment'] != null,
        'has_new_reply': false,
        'unread_count': 0,
        'messages': [first],
        'last_message': first,
      });
      return _json({'data': tickets.last}, status: 201);
    }
    final requested = int.tryParse(path.split('/')[3]);
    final ticket = tickets.singleWhere((item) => item['id'] == requested);
    final detail = '$_route/$requested';
    if (request.method == 'GET' && path == detail) {
      return _json({'data': ticket});
    }
    if (request.method == 'POST' && path == '$detail/read') {
      reads++;
      ticket.addAll({'unread_count': 0, 'has_new_reply': false});
      return _json({'data': ticket});
    }
    if (request.method == 'POST' && path == '$detail/messages') {
      replies++;
      if (ticket['can_reply'] == false) return _json({}, status: 409);
      final form = request.data as FormData;
      await stream?.drain<void>();
      final text = Map.fromEntries(form.fields)['body']?.trim() ?? '';
      if (text.isEmpty && form.files.isEmpty) return _json({}, status: 422);
      final sent = _message(13 + replies, text);
      if (form.files.isNotEmpty) {
        final file = form.files.single;
        if (file.key != 'attachment') throw StateError('Wrong reply field');
        sent['attachment'] = {
          'name': file.value.filename,
          'size': file.value.length,
          'mime_type': file.value.contentType.toString(),
        };
      }
      (ticket['messages'] as List).add(sent);
      ticket.addAll({
        'status': 'open',
        'status_label': 'open',
        'last_message': sent,
      });
      return _json({'data': sent, 'ticket': ticket}, status: 201);
    }
    throw StateError('Unexpected fixture endpoint: $path');
  }

  @override
  void close({bool force = false}) {}
}
