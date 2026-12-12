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
  const ServerFailure({required this.errorCode, this.message, this.statusCode});
  final ServerErrorCode errorCode;

  /// Optional backend message. UI supplies a localized fallback when absent.
  final String? message;
  final int? statusCode;
  @override
  List<Object?> get props => [errorCode, message, statusCode];
}

final class CacheFailure extends Failure {
  const CacheFailure();
  @override
  List<Object?> get props => [];
}
