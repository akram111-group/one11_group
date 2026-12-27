import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/features/notifications/data/notification_api.dart';
import 'package:one11_group/features/notifications/presentation/blocs/unread_count/notification_unread_count_bloc.dart';

class _DelayedApi extends Fake implements NotificationApi {
  final started = Completer<void>();
  final result = Completer<int>();
  @override
  Future<int> unreadCount(int revision) {
    if (!started.isCompleted) started.complete();
    return result.future;
  }
}

void main() {
  for (final close in [true, false]) {
    test(
      'pending count completes before the network on ${close ? "close" : "logout"}',
      () async {
        final api = _DelayedApi();
        final bloc = NotificationUnreadCountBloc(
          api: api,
          isCurrent: (_) => true,
        );
        addTearDown(bloc.close);
        final event = NotificationUnreadCountRequested(1, reload: false);
        bloc.add(event);
        await api.started.future;
        if (close) {
          await bloc.close();
        } else {
          bloc.add(NotificationUnreadCountCleared());
          await bloc.stream.first;
        }
        expect(event.completed.isCompleted, isTrue);
        api.result.complete(10);
        await pumpEventQueue();
        expect(bloc.state.count, isNull);
      },
    );
  }

  test(
    'unchanged badge skips redundant states while reload still refreshes the inbox',
    () async {
      final api = _DelayedApi()..result.complete(4);
      final bloc = NotificationUnreadCountBloc(
        api: api,
        isCurrent: (_) => true,
      );
      addTearDown(bloc.close);
      final states = <NotificationUnreadCountState>[];
      final subscription = bloc.stream.listen(states.add);
      addTearDown(subscription.cancel);
      for (final reload in [false, false, true]) {
        final event = NotificationUnreadCountRequested(1, reload: reload);
        bloc.add(event);
        await event.completed.future;
      }
      await pumpEventQueue();
      expect(states.map((state) => state.count), [4, 4]);
      expect(states.map((state) => state.reload), [0, 1]);
    },
  );
}
