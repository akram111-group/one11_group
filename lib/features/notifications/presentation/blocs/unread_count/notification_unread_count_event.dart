part of 'notification_unread_count_bloc.dart';

sealed class NotificationUnreadCountEvent {}

final class NotificationUnreadCountRequested
    extends NotificationUnreadCountEvent {
  NotificationUnreadCountRequested(this.revision, {required this.reload});
  final int revision;
  final bool reload;
  final completed = Completer<void>();
}

final class NotificationUnreadCountCleared
    extends NotificationUnreadCountEvent {}
