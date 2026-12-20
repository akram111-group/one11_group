import 'dart:typed_data';
import 'package:dio/dio.dart';

/// Exercises the actual generated logout request without opening a socket.
class LogoutHttpFixture implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method != 'GET' || options.uri.path != '/api/logout') {
      throw StateError('Unexpected request in logout fixture');
    }
    requests.add(options);
    return ResponseBody.fromString(
      '{"message":"Successfully logged out!","data":null}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
