import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'network/interceptor/auth_interceptor.dart';

Future<Uint8List> readBoundedBytes(
  Stream<List<int>> stream, {
  required int maxBytes,
  bool Function()? current,
}) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (current != null && !current()) {
      throw const FormatException('Session changed');
    }
    if (builder.length + chunk.length > maxBytes) {
      throw const FormatException('File too large');
    }
    builder.add(chunk);
  }
  return builder.takeBytes();
}

Future<Uint8List> downloadFileBytes(
  Dio dio,
  String path, {
  Map<String, dynamic>? query,
  required bool Function() current,
  required int maxBytes,
}) async {
  // The download endpoint is public. Never include bearer credentials,
  // even when the server redirects to a temporary storage URL.
  Options options() => Options(
    responseType: ResponseType.stream,
    followRedirects: false,
    extra: {AuthInterceptor.skipAuth: true},
    validateStatus: (s) => s == 200 || s == 302,
  );
  var response = await dio.get<ResponseBody>(
    path,
    queryParameters: query,
    options: options(),
  );
  if (response.statusCode == 302) {
    await response.data?.stream.listen(null).cancel();
    final url = Uri.tryParse(response.headers.value('location') ?? '');
    if (!current() ||
        url == null ||
        url.scheme != 'https' ||
        url.userInfo.isNotEmpty ||
        url.port != 443 ||
        !url.host.endsWith('.amazonaws.com') ||
        !url.queryParameters.containsKey('X-Amz-Signature')) {
      throw const FormatException('Invalid redirect');
    }
    response = await dio.getUri<ResponseBody>(url, options: options());
  }
  if (!current() || response.statusCode != 200 || response.data == null) {
    await response.data?.stream.listen(null).cancel();
    throw const FormatException();
  }
  return readBoundedBytes(
    response.data!.stream,
    current: current,
    maxBytes: maxBytes,
  );
}
