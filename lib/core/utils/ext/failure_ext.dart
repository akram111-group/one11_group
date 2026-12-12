import 'package:flutter/material.dart';

import '../../domain/entities/failures.dart';
import 'build_context_ext.dart';

extension FailureExt on Failure {
  String localizedMessage(BuildContext context) => switch (this) {
    ServerFailure(errorCode: ServerErrorCode.noInternetConnection) =>
      context.l10n.no_internet_message,
    ServerFailure(errorCode: ServerErrorCode.timeout) =>
      context.l10n.request_timeout_message,
    ServerFailure(errorCode: ServerErrorCode.unauthenticated) =>
      context.l10n.session_expired_message,
    ServerFailure(errorCode: ServerErrorCode.forbidden) =>
      context.l10n.access_denied_message,
    ServerFailure(errorCode: ServerErrorCode.cancelled) =>
      context.l10n.request_cancelled_message,
    ServerFailure(errorCode: ServerErrorCode.serviceUnavailable) =>
      context.l10n.service_unavailable_message,
    ServerFailure(message: final String message) => message,
    _ => context.l10n.something_went_wrong_message,
  };
}
