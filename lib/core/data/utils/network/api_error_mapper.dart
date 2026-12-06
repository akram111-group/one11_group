import 'package:dio/dio.dart';

import '../../../domain/entities/failures.dart';

abstract final class ApiErrorMapper {
  static ServerFailure fromDio(DioException error) {
    final status = error.response?.statusCode;
    final code = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => ServerErrorCode.timeout,
      DioExceptionType.connectionError => ServerErrorCode.noInternetConnection,
      DioExceptionType.cancel => ServerErrorCode.cancelled,
      _ => switch (status) {
        400 => ServerErrorCode.invalidData,
        401 => ServerErrorCode.unauthenticated,
        403 => ServerErrorCode.forbidden,
        404 => ServerErrorCode.notFound,
        422 => ServerErrorCode.wrongInput,
        429 => ServerErrorCode.tooManyRequests,
        final int value when value >= 500 => ServerErrorCode.serverError,
        _ => ServerErrorCode.unknown,
      },
    };
    final data = error.response?.data;
    return ServerFailure(
      errorCode: code,
      statusCode: status,
      message: data is Map
          ? errorMessage(data['errors']) ??
                errorMessage(data['message']) ??
                errorMessage(data['error'])
          : null,
    );
  }

  /// Accepts the string/list/field-error envelopes used by the reference API.
  static String? errorMessage(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is Map) {
      if (value['field'] is String && value['error'] is String) {
        return '${value['field']}: ${value['error']}';
      }
      for (final item in value.values) {
        final message = errorMessage(item);
        if (message != null) return message;
      }
    }
    if (value is Iterable) {
      for (final item in value) {
        final message = errorMessage(item);
        if (message != null) return message;
      }
    }
    return null;
  }
}
