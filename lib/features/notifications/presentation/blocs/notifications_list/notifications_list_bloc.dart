import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../community/domain/entities/community_overview.dart';
import '../../../../community/domain/repositories/community_browse_repository.dart';
import '../../../data/notification_api.dart';
import '../../../data/notifications_repository.dart';
import '../push/push_bloc.dart';

part 'notifications_list_event.dart';
part 'notifications_list_state.dart';

class NotificationsListScope {
  const NotificationsListScope({
    required this.push,
    required this.revision,
    required this.feed,
    required this.destination,
  });
  final PushBloc push;
  final int revision;
  final InboxFeed feed;
  final PushDestination destination;
}

@injectable
class NotificationsListBloc
    extends Bloc<NotificationsListEvent, NotificationsListState> {
  NotificationsListBloc({
    @factoryParam required this.scope,
    required this.communityRepository,
  }) : notificationsRepository = scope.push.notificationsRepository,
       super(
         NotificationsListState(
           focus:
               scope.destination.id ??
               (scope.feed == InboxFeed.latest
                   ? scope.destination.generalId
                   : null),
           community: scope.destination.communityId,
         ),
       ) {
    pagingController = PagingController<int, InboxItem>(
      getNextPageKey: _getNextPageKey,
      fetchPage: _fetchNotificationsPage,
    );
    on<NotificationsListStarted>(_onStarted);
    on<NotificationsRefreshRequested>(_onRefreshRequested);
    on<NotificationsMoreRequested>(_onMoreRequested);
    on<NotificationsFilterChanged>(_onFilterChanged);
    on<NotificationsPageChanged>(_onPageChanged);
    on<NotificationsCommunitySelected>(_onCommunitySelected);
    on<NotificationReadRequested>(_onReadRequested);
    on<NotificationLikeRequested>(_onLikeRequested);
    on<NotificationsReadAllRequested>(_onReadAllRequested);
  }

  final NotificationsListScope scope;
  final NotificationsRepository notificationsRepository;
  final CommunityBrowseRepository communityRepository;
  late final PagingController<int, InboxItem> pagingController;
  final _refreshCompleters = <Completer<void>>{};
  final _readIds = <String>{};
  int _requestRevision = 0;
  bool _arabic = false,
      _deferred = false,
      _canLoadMore = true,
      _disposed = false;
  bool get _valid =>
      !_disposed &&
      !isClosed &&
      scope.push.auth.state == AuthStatus.authenticated &&
      scope.push.auth.revision == scope.revision;
  bool get _latest => scope.feed == InboxFeed.latest;
  bool get _communityFeed => scope.feed == InboxFeed.community;

  Future<void> _onStarted(
    NotificationsListStarted event,
    Emitter<NotificationsListState> emit,
  ) {
    _arabic = event.arabic;
    return _refresh(emit);
  }

  Future<void> refreshFirstPage() {
    if (!_valid) return Future.value();
    final completer = Completer<void>();
    _refreshCompleters.add(completer);
    add(NotificationsRefreshRequested(completer: completer));
    return completer.future;
  }

  Future<void> _onRefreshRequested(
    NotificationsRefreshRequested event,
    Emitter<NotificationsListState> emit,
  ) async {
    final completer = event.completer;
    try {
      if (completer != null && _valid) {
        unawaited(scope.push.refreshInbox(reload: false));
      }
      await _refresh(emit);
    } finally {
      if (completer != null && _refreshCompleters.remove(completer)) {
        completer.complete();
      }
    }
  }

  Future<void> _refresh(Emitter<NotificationsListState> emit) async {
    if (state.pendingNotificationIds.isNotEmpty || state.isMarkingAllAsRead) {
      _deferred = true;
      return;
    }
    await _load(emit);
  }

  void _resumeRefresh() {
    if (_valid &&
        _deferred &&
        state.pendingNotificationIds.isEmpty &&
        !state.isMarkingAllAsRead) {
      _deferred = false;
      add(const NotificationsRefreshRequested());
    }
  }

  int? _getNextPageKey(PagingState<int, InboxItem> page) =>
      _canLoadMore ? (page.keys?.lastOrNull ?? 0) + 1 : null;

  Future<List<InboxItem>> _fetchNotificationsPage(int pageKey) async {
    final revision = _requestRevision;
    final result = await notificationsRepository.fetchNotifications(
      revision: scope.revision,
      feed: scope.feed,
      page: pageKey,
      communityId: state.community,
      arabic: _arabic,
    );
    if (!_valid || revision != _requestRevision) return [];
    return result.fold(
      (failure) => throw NotificationsPagingException(failure),
      (response) {
        final ids =
            pagingController.items
                ?.map((item) => item.id)
                .whereType<String>()
                .toSet() ??
            <String>{};
        final items = response.items
            .where((item) => item.id == null || ids.add(item.id!))
            .map(
              (item) => item.unread && _readIds.contains(item.id)
                  ? item.asRead()
                  : item,
            )
            .toList();
        _canLoadMore = response.hasMore && items.isNotEmpty;
        return items;
      },
    );
  }

  // The UI shows four rows at a time. Server pages may contain a different
  // number of rows, especially when the unread filter is applied locally.
  Future<void> _fetchNextPage() async {
    final done = Completer<void>();
    void onChanged() {
      if (!pagingController.value.isLoading && !done.isCompleted) {
        done.complete();
      }
    }

    pagingController.addListener(onChanged);
    try {
      pagingController.fetchNextPage();
      await done.future;
    } finally {
      pagingController.removeListener(onChanged);
    }
  }

  Future<void> _load(
    Emitter<NotificationsListState> emit, {
    bool append = false,
  }) async {
    if (!_valid || (append && (state.loading || !state.more))) return;
    final revision = ++_requestRevision;
    bool current() => _valid && !emit.isDone && revision == _requestRevision;
    if (!append) {
      pagingController.refresh();
      _canLoadMore = true;
    }
    emit(state.copyWith(loading: true));
    try {
      if (_communityFeed && !append) {
        final membership = await communityRepository.getOverview();
        if (!current()) return;
        final overview = membership.fold(
          (failure) => throw NotificationsPagingException(failure),
          (value) => value,
        );
        final joined = overview.communities
            .where((c) => overview.joinedIds.contains(c.id))
            .toList();
        final slug = scope.destination.slug;
        final requested =
            state.community ??
            joined.where((c) => c.slug == slug && slug != null).firstOrNull?.id;
        if (slug != null && !joined.any((c) => c.id == requested)) {
          // Never replace a linked private group with another membership.
          emit(
            const NotificationsListState(
              loading: false,
              open: PushDestination.latest,
            ),
          );
          return;
        }
        final community = joined.any((c) => c.id == requested)
            ? requested
            : joined.where((c) => c.id == overview.activeId).firstOrNull?.id ??
                  joined.firstOrNull?.id;
        if (community == null) {
          emit(NotificationsListState(loading: false, focus: state.focus));
          return;
        }
        emit(state.copyWith(joined: joined, community: community));
      }
      late List<InboxItem> loaded;
      late int page;
      late int index;
      do {
        await _fetchNextPage();
        if (!current()) return;
        if (pagingController.error
            case final NotificationsPagingException error) {
          throw error;
        }
        if (!_canLoadMore) {
          pagingController.value = pagingController.value.copyWith(
            hasNextPage: false,
          );
        }
        loaded = [...?pagingController.items];
        page = pagingController.value.keys!.last;
        index = loaded.indexWhere(
          (e) => state.focus != null && e.id == state.focus,
        );
      } while (_canLoadMore &&
          ((state.focus != null && index < 0 && page < 5) ||
              (_latest &&
                  !append &&
                  (state.unreadOnly
                      ? !loaded.any((item) => item.unread)
                      : loaded.length < NotificationsListState.pageSize))));
      if (index > 0) loaded.insert(0, loaded.removeAt(index));
      emit(
        state.copyWith(
          items: loaded,
          page: page,
          more: _canLoadMore,
          loading: false,
          visiblePage: _latest && !append ? 0 : state.visiblePage,
          scrollToTop: state.focus != null,
        ),
      );
    } on NotificationsPagingException catch (error) {
      if (!current()) return;
      final clear =
          _communityFeed && !append ||
          error.failure is ServerFailure &&
              [401, 403].contains((error.failure as ServerFailure).statusCode);
      if (clear) pagingController.refresh();
      emit(
        state.copyWith(
          loading: false,
          failure: error.failure,
          items: clear ? [] : null,
          more: !clear && append && state.more,
          page: clear ? 0 : null,
          visiblePage: clear ? 0 : null,
        ),
      );
    }
  }

  Future<void> _onMoreRequested(
    NotificationsMoreRequested event,
    Emitter<NotificationsListState> emit,
  ) => _load(emit, append: true);

  Future<void> _onCommunitySelected(
    NotificationsCommunitySelected event,
    Emitter<NotificationsListState> emit,
  ) async {
    if (!_valid ||
        state.busy ||
        event.id == state.community ||
        !state.joined.any((c) => c.id == event.id)) {
      return;
    }
    _readIds.clear();
    emit(
      state.copyWith(
        community: event.id,
        clearFocus: true,
        items: [],
        page: 0,
        more: false,
      ),
    );
    await _load(emit);
  }

  Future<void> _findPage(
    Emitter<NotificationsListState> emit,
    int offset,
  ) async {
    while (_valid &&
        state.filtered.length <= offset &&
        state.more &&
        !state.loading) {
      await _load(emit, append: true);
      if (state.failure != null) break;
    }
  }

  Future<void> _onPageChanged(
    NotificationsPageChanged event,
    Emitter<NotificationsListState> emit,
  ) async {
    if (!_valid || state.busy) return;
    final next = state.visiblePage + (event.next ? 1 : -1);
    if (next < 0) return;
    if (event.next) {
      final offset = next * NotificationsListState.pageSize;
      await _findPage(emit, offset);
      if (!_valid || state.filtered.length <= offset) return;
    }
    emit(state.copyWith(visiblePage: next, scrollToTop: true));
  }

  Future<void> _onFilterChanged(
    NotificationsFilterChanged event,
    Emitter<NotificationsListState> emit,
  ) async {
    if (!_valid || state.busy || state.unreadOnly == event.unread) return;
    emit(
      state.copyWith(
        unreadOnly: event.unread,
        visiblePage: 0,
        scrollToTop: true,
      ),
    );
    await _findPage(emit, 0);
  }

  bool _canUpdate(InboxItem item) =>
      _valid &&
      scope.feed != InboxFeed.chat &&
      !state.loading &&
      !state.isMarkingAllAsRead &&
      state.items.contains(item) &&
      item.id != null &&
      !state.pendingNotificationIds.contains(item.id);

  List<InboxItem> _updateLoadedItems(InboxItem item, InboxItem updated) {
    if (!updated.unread && item.id != null) _readIds.add(item.id!);
    InboxItem replace(InboxItem value) =>
        identical(value, item) ? updated : value;
    pagingController.mapItems(replace);
    return state.items.map(replace).toList();
  }

  Future<void> _onReadRequested(
    NotificationReadRequested event,
    Emitter<NotificationsListState> emit,
  ) async {
    final item = event.item;
    if (!_canUpdate(item)) return;
    final id = item.id!;
    emit(
      state.copyWith(
        pendingNotificationIds: {...state.pendingNotificationIds, id},
      ),
    );
    Failure? failure;
    if (item.unread) {
      final result = await notificationsRepository.markAsRead(
        revision: scope.revision,
        feed: scope.feed,
        item: item,
        arabic: _arabic,
      );
      if (!_valid || emit.isDone) return;
      result.fold(
        (error) {
          failure = error;
        },
        (updated) {
          emit(state.copyWith(items: _updateLoadedItems(item, updated)));
          unawaited(scope.push.refreshInbox(reload: false));
        },
      );
      if (failure == null &&
          _latest &&
          state.unreadOnly &&
          state.filtered.length <= state.offset) {
        await _findPage(emit, state.offset);
        if (!_valid || emit.isDone) return;
        if (state.visiblePage > 0 && state.filtered.length <= state.offset) {
          emit(
            state.copyWith(
              visiblePage: state.visiblePage - 1,
              failure: state.failure,
            ),
          );
        }
      }
    }
    final open =
        failure == null &&
        event.open &&
        item.destination != PushDestination.latest &&
        item.destination != PushDestination.chat;
    emit(
      state.copyWith(
        pendingNotificationIds: {...state.pendingNotificationIds}..remove(id),
        failure: failure ?? state.failure,
        open: open ? item.destination : null,
      ),
    );
    _resumeRefresh();
  }

  Future<void> _onLikeRequested(
    NotificationLikeRequested event,
    Emitter<NotificationsListState> emit,
  ) async {
    final item = event.item;
    if (!_canUpdate(item)) return;
    final id = item.id!;
    emit(
      state.copyWith(
        pendingNotificationIds: {...state.pendingNotificationIds, id},
      ),
    );
    final result = await notificationsRepository.toggleLike(
      revision: scope.revision,
      item: item,
      arabic: _arabic,
    );
    if (!_valid || emit.isDone) return;
    final pendingNotificationIds = {...state.pendingNotificationIds}
      ..remove(id);
    result.fold(
      (failure) => emit(
        state.copyWith(
          pendingNotificationIds: pendingNotificationIds,
          failure: failure,
        ),
      ),
      (updated) => emit(
        state.copyWith(
          pendingNotificationIds: pendingNotificationIds,
          items: _updateLoadedItems(item, updated),
        ),
      ),
    );
    _resumeRefresh();
  }

  Future<void> _onReadAllRequested(
    NotificationsReadAllRequested event,
    Emitter<NotificationsListState> emit,
  ) async {
    if (!_valid || !_latest || state.busy) return;
    emit(state.copyWith(isMarkingAllAsRead: true));
    // The API marks one item at a time. Read every page before the first
    // write so changes to the unread list cannot shift the next page.
    while (_valid && state.more) {
      await _load(emit, append: true);
      if (state.failure != null) break;
    }
    var partial = state.failure != null;
    for (final item in state.items) {
      if (!_valid || partial) break;
      if (!item.unread) continue;
      final result = await notificationsRepository.markAsRead(
        revision: scope.revision,
        feed: scope.feed,
        item: item,
        arabic: _arabic,
      );
      if (!_valid || emit.isDone) return;
      result.fold(
        (failure) {
          partial = true;
        },
        (updated) =>
            emit(state.copyWith(items: _updateLoadedItems(item, updated))),
      );
    }
    if (!_valid || emit.isDone) return;
    emit(
      state.copyWith(
        isMarkingAllAsRead: false,
        visiblePage: 0,
        partial: partial,
        scrollToTop: !partial,
      ),
    );
    unawaited(scope.push.refreshInbox(reload: false));
    _resumeRefresh();
  }

  @override
  Future<void> close() {
    _disposed = true;
    _requestRevision++;
    for (final pending in _refreshCompleters) {
      pending.complete();
    }
    _refreshCompleters.clear();
    pagingController.cancel();
    pagingController.dispose();
    return super.close();
  }
}

class NotificationsPagingException implements Exception {
  const NotificationsPagingException(this.failure);
  final Failure failure;
}
