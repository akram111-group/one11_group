part of 'push_bloc.dart';

enum PushResult { success, denied, unavailable, failed, cancelled }

final class PushState {
  const PushState({
    this.userId,
    this.revision,
    this.busy = false,
    this.unreadCount,
  });
  final int? userId;
  final int? revision;
  final bool busy;
  final int? unreadCount;

  bool enabledFor(int? user, int currentRevision) =>
      user != null && user == userId && revision == currentRevision;
}
