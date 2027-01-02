part of 'support_access_bloc.dart';

sealed class SupportAccessEvent {
  const SupportAccessEvent();
}

final class SupportAccessRequested extends SupportAccessEvent {
  const SupportAccessRequested({required this.revision});
  final int revision;
}

final class SupportAccessCleared extends SupportAccessEvent {
  const SupportAccessCleared();
}
