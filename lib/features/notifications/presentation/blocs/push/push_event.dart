part of 'push_bloc.dart';

sealed class PushEvent {}

final class GeneralNotificationOpened extends PushEvent {
  GeneralNotificationOpened(this.revision, this.id);
  final int revision;
  final String id;
}

final class PushRestoreRequested extends PushEvent {
  PushRestoreRequested(this.revision);
  final int revision;
  final result = Completer<PushResult>();
}

final class PushPreferenceChanged extends PushEvent {
  PushPreferenceChanged(
    this.revision,
    this.userId,
    this.enabled, {
    this.automatic = false,
  });
  final bool automatic;
  final int revision, userId;
  final bool enabled;
  final result = Completer<PushResult>();
}

// SDK token rotation, badge updates and session changes also update the UI.
final class _PushRegistrationChanged extends PushEvent {}
