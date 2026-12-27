import 'dart:async';

import 'package:dio/dio.dart';

/// One signal can cancel all HTTP requests needed for a single screen load.
CancelToken? cancelWhen(Future<void>? signal) {
  if (signal == null) return null;
  final token = CancelToken();
  unawaited(signal.then((_) => token.cancel()));
  return token;
}
