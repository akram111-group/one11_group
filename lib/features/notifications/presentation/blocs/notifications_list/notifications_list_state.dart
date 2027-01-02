part of 'notifications_list_bloc.dart';

final class NotificationsListState {
  const NotificationsListState({
    this.items = const [],
    this.pendingNotificationIds = const {},
    this.joined = const [],
    this.community,
    this.focus,
    this.failure,
    this.page = 0,
    this.visiblePage = 0,
    this.more = false,
    this.loading = true,
    this.unreadOnly = false,
    this.isMarkingAllAsRead = false,
    this.open,
    this.partial = false,
    this.scrollToTop = false,
  });
  final List<InboxItem> items;
  final Set<String> pendingNotificationIds;
  final List<BrowsableCommunity> joined;
  final int? community;
  final String? focus;
  final Failure? failure;
  final int page, visiblePage;
  final bool more, loading, unreadOnly, isMarkingAllAsRead;
  final PushDestination? open;
  final bool partial, scrollToTop;

  static const pageSize = 4;
  bool get busy =>
      loading || isMarkingAllAsRead || pendingNotificationIds.isNotEmpty;
  int get offset => visiblePage * pageSize;
  List<InboxItem> get filtered =>
      unreadOnly ? items.where((e) => e.unread).toList() : items;

  NotificationsListState copyWith({
    List<InboxItem>? items,
    Set<String>? pendingNotificationIds,
    List<BrowsableCommunity>? joined,
    int? community,
    bool clearFocus = false,
    Failure? failure,
    int? page,
    int? visiblePage,
    bool? more,
    bool? loading,
    bool? unreadOnly,
    bool? isMarkingAllAsRead,
    PushDestination? open,
    bool partial = false,
    bool scrollToTop = false,
  }) => NotificationsListState(
    items: items == null ? this.items : List.unmodifiable(items),
    pendingNotificationIds: pendingNotificationIds == null
        ? this.pendingNotificationIds
        : Set.unmodifiable(pendingNotificationIds),
    joined: joined == null ? this.joined : List.unmodifiable(joined),
    community: community ?? this.community,
    focus: clearFocus ? null : focus,
    failure: failure,
    page: page ?? this.page,
    visiblePage: visiblePage ?? this.visiblePage,
    more: more ?? this.more,
    loading: loading ?? this.loading,
    unreadOnly: unreadOnly ?? this.unreadOnly,
    isMarkingAllAsRead: isMarkingAllAsRead ?? this.isMarkingAllAsRead,
    open: open,
    partial: partial,
    scrollToTop: scrollToTop,
  );
}
