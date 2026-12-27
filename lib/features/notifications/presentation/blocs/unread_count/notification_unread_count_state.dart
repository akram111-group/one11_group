part of 'notification_unread_count_bloc.dart';

final class NotificationUnreadCountState {
  const NotificationUnreadCountState({
    this.count,
    this.revision,
    this.reload = 0,
  });
  final int? count;
  final int? revision;
  final int reload;
}
