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

  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(request);
    final creating = request.method == 'POST';
    final listing = !creating && request.path == 'mobile/support/tickets';
    if (creating) {
      final input = request.data as Map;
      tickets.add({
        'id': 42 + tickets.length,
        'source': 'mobile',
        'user_id': 101,
        'topic': input['topic'],
        'body': input['body'],
        'status': 'open',
        'created_at': '2026-12-21T09:12:00Z',
        'has_screenshot': false,
      });
    }
    return ResponseBody.fromString(
      jsonEncode({
        if (listing) ...{
          'current_page': 1,
          'last_page': 1,
          'per_page': 20,
          'total': tickets.length,
        },
        'data': listing
            ? tickets.reversed.toList()
            : creating
            ? tickets.last
            : tickets.singleWhere(
                (t) => t['id'].toString() == request.path.split('/').last,
              ),
      }),
      creating ? 201 : 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
