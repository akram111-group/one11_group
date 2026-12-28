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
        SupportRemoteDataSource(fixture.dio, _Config()),
        getIt<AuthBloc>(),
        AccountDesignFixture(),
      ),
    );
    return fixture;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(request);
    Object data;
    if (request.method == 'POST') {
      final input = request.data as Map;
      final ticket = <String, dynamic>{
        'id': 42 + tickets.length,
        'ticket_number': 'CT-20261221-ABC${123 + tickets.length}',
        'name': input['name'],
        'message': input['message'],
        'status': 'open',
        'created_at': '2026-12-21T09:12:00Z',
        'comment': null,
        'comments': <Object>[],
      };
      tickets.add(ticket);
      data = ticket;
    } else if (request.path.endsWith('/comments')) {
      data = [
        {
          'id': 7,
          'contact_us_ticket_id': int.parse(request.path.split('/')[2]),
          'comment': 'We are checking this.',
          'created_at': '2026-12-21T10:05:00Z',
          'user': {'name': 'Support'},
        },
      ];
    } else if (request.path == 'contact-us/tickets') {
      data = tickets;
    } else {
      data = tickets.singleWhere(
        (ticket) => ticket['ticket_number'] == request.path.split('/').last,
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'message': request.method == 'POST'
            ? 'Ticket created successfully.'
            : '',
        'data': data,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
