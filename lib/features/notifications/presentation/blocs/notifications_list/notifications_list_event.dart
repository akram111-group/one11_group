part of 'notifications_list_bloc.dart';

sealed class NotificationsListEvent {
  const NotificationsListEvent();
}

final class NotificationsListStarted extends NotificationsListEvent {
  const NotificationsListStarted(this.arabic);
  final bool arabic;
}

final class NotificationsRefreshRequested extends NotificationsListEvent {
  const NotificationsRefreshRequested({this.completer});
  final Completer<void>? completer;
}

final class NotificationsMoreRequested extends NotificationsListEvent {
  const NotificationsMoreRequested();
}

final class NotificationsPageChanged extends NotificationsListEvent {
  const NotificationsPageChanged({required this.next});
  final bool next;
}

final class NotificationsFilterChanged extends NotificationsListEvent {
  const NotificationsFilterChanged(this.unread);
  final bool unread;
}

final class NotificationsCommunitySelected extends NotificationsListEvent {
  const NotificationsCommunitySelected(this.id);
  final int id;
}

final class NotificationReadRequested extends NotificationsListEvent {
  const NotificationReadRequested(this.item, {this.open = false});
  final InboxItem item;
  final bool open;
}

final class NotificationLikeRequested extends NotificationsListEvent {
  const NotificationLikeRequested(this.item);
  final InboxItem item;
}

final class NotificationsReadAllRequested extends NotificationsListEvent {
  const NotificationsReadAllRequested();
}
