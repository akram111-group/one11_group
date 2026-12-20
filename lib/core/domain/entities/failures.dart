import 'package:equatable/equatable.dart';

enum ServerErrorCode {
  noInternetConnection,
  timeout,
  cancelled,
  unauthenticated,
  forbidden,
  notFound,
  invalidData,
  wrongInput,
  tooManyRequests,
  serverError,
  serviceUnavailable,
  unknown,
}

sealed class Failure extends Equatable {
  const Failure();
}

final class ServerFailure extends Failure {
  const ServerFailure({
    required this.errorCode,
    this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.retryAfter,
  });
  final ServerErrorCode errorCode;

  /// Optional backend message. UI supplies a localized fallback when absent.
  final String? message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  final Duration? retryAfter;
  @override
  List<Object?> get props => [
    errorCode,
    message,
    statusCode,
    fieldErrors,
    retryAfter,
  ];
}

final class CacheFailure extends Failure {
  const CacheFailure();
  @override
  List<Object?> get props => [];
}
