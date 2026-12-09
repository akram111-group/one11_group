import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/utils/network/api_error_mapper.dart';
import 'package:one11_group/core/domain/entities/failures.dart';

// Exercise actual HTTP transport locally, without sending test data or
// credentials to placeholder or production endpoints.
void main() {
  late HttpServer server;
  late Dio dio;
  late Completer<void> slowRequestStarted;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    slowRequestStarted = Completer<void>();
    dio = Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:${server.port}',
        connectTimeout: const Duration(seconds: 2),
        receiveTimeout: const Duration(seconds: 2),
      ),
    );
    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      switch (request.uri.path) {
        case '/slow':
          if (!slowRequestStarted.isCompleted) slowRequestStarted.complete();
          await Future<void>.delayed(const Duration(milliseconds: 250));
          request.response.write(jsonEncode({'ok': true}));
        case '/server-error':
          request.response.statusCode = 503;
          request.response.write(jsonEncode({'message': 'Try again later'}));
        default:
          request.response.write(jsonEncode({'ok': true}));
      }
      try {
        await request.response.close();
      } on SocketException {
        // A cancelled or timed-out client has already closed its connection.
      }
    });
  });

  tearDown(() async {
    dio.close(force: true);
    await server.close(force: true);
  });

  Future<DioException> requestFailure(Future<Response<dynamic>> request) async {
    try {
      await request;
      fail('The request should fail');
    } on DioException catch (error) {
      return error;
    }
  }

  test('HTTP success and server failure preserve response details', () async {
    expect((await dio.get<Map<String, dynamic>>('/health')).data?['ok'], true);
    final failure = ApiErrorMapper.fromDio(
      await requestFailure(dio.get<dynamic>('/server-error')),
    );
    expect(failure.errorCode, ServerErrorCode.serverError);
    expect(failure.statusCode, 503);
    expect(failure.message, 'Try again later');
  });

  test(
    'a slow HTTP response becomes a timeout and a retry can succeed',
    () async {
      final failure = ApiErrorMapper.fromDio(
        await requestFailure(
          dio.get<dynamic>(
            '/slow',
            options: Options(receiveTimeout: const Duration(milliseconds: 50)),
          ),
        ),
      );
      expect(failure.errorCode, ServerErrorCode.timeout);
      expect(
        (await dio.get<Map<String, dynamic>>('/health')).data?['ok'],
        true,
      );
    },
  );

  test('an in-flight HTTP request can be cancelled', () async {
    final cancelToken = CancelToken();
    final pending = requestFailure(
      dio.get<dynamic>('/slow', cancelToken: cancelToken),
    );
    await slowRequestStarted.future;
    cancelToken.cancel('test request cancelled');
    expect(
      ApiErrorMapper.fromDio(await pending).errorCode,
      ServerErrorCode.cancelled,
    );
  });

  test('an unreachable endpoint becomes a connection failure', () async {
    await server.close(force: true);
    final failure = ApiErrorMapper.fromDio(
      await requestFailure(dio.get<dynamic>('/health')),
    );
    expect(failure.errorCode, ServerErrorCode.noInternetConnection);
  });
}
