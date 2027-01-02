part of 'application_submission_bloc.dart';

sealed class ApplicationSubmissionState {
  const ApplicationSubmissionState();
}

final class ApplicationSubmissionInitial extends ApplicationSubmissionState {
  const ApplicationSubmissionInitial();
}

final class ApplicationSubmissionLoading extends ApplicationSubmissionState {
  const ApplicationSubmissionLoading();
}

final class ApplicationSubmissionSuccessful extends ApplicationSubmissionState {
  const ApplicationSubmissionSuccessful(this.receipt);
  final String receipt;
}

final class ApplicationSubmissionFailure extends ApplicationSubmissionState {
  const ApplicationSubmissionFailure(
    this.failure, {
    required this.checkBeforeRetry,
  });
  final Failure failure;
  final bool checkBeforeRetry;
}
