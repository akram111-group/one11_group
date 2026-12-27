import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/notification_api.dart';

part 'notification_unread_count_event.dart';
part 'notification_unread_count_state.dart';

/// Session-only state, independent of permission to display device alerts.
class NotificationUnreadCountBloc
    extends Bloc<NotificationUnreadCountEvent, NotificationUnreadCountState> {
  NotificationUnreadCountBloc({required this.api, required this.isCurrent})
    : super(const NotificationUnreadCountState()) {
    on<NotificationUnreadCountRequested>(_onRequested);
    on<NotificationUnreadCountCleared>(_onCleared);
  }

  void _onCleared(
    NotificationUnreadCountCleared event,
    Emitter<NotificationUnreadCountState> emit,
  ) {
    _finishPending();
    emit(const NotificationUnreadCountState());
  }

  final NotificationApi api;
  final bool Function(int revision) isCurrent;
  NotificationUnreadCountRequested? _pending;

  void _finishPending() {
    final previous = _pending;
    _pending = null;
    if (previous != null && !previous.completed.isCompleted) {
      previous.completed.complete();
    }
  }

  @override
  Future<void> close() {
    _finishPending();
    return super.close();
  }

  Future<void> _onRequested(
    NotificationUnreadCountRequested event,
    Emitter<NotificationUnreadCountState> emit,
  ) async {
    try {
      final revision = event.revision;
      if (isClosed || !isCurrent(revision)) return;
      _finishPending();
      _pending = event;
      if (event.reload) {
        emit(
          NotificationUnreadCountState(
            revision: revision,
            count: state.revision == revision ? state.count : null,
            reload: state.reload + 1,
          ),
        );
      }
      final count = await api.unreadCount(revision);
      if (emit.isDone || _pending != event || !isCurrent(revision)) return;
      if (state.revision == revision && state.count == count) return;
      emit(
        NotificationUnreadCountState(
          count: count,
          revision: revision,
          reload: state.reload,
        ),
      );
    } on Exception {
      // Keep the last confirmed value for the current session when offline.
    } finally {
      if (_pending == event) _pending = null;
      if (!event.completed.isCompleted) event.completed.complete();
    }
  }
}
