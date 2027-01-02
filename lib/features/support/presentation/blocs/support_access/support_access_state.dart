part of 'support_access_bloc.dart';

sealed class SupportAccessState {
  const SupportAccessState();
}

final class SupportAccessInitial extends SupportAccessState {
  const SupportAccessInitial();
}

final class SupportAccessLoading extends SupportAccessState {
  const SupportAccessLoading();
}

final class SupportAccessSuccessful extends SupportAccessState {
  const SupportAccessSuccessful();
}

final class SupportAccessFailure extends SupportAccessState {
  const SupportAccessFailure(this.failure);
  final Failure failure;
}
