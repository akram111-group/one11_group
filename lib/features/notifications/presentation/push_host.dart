import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../core/presentation/routes/app_router.dart';
import '../../../core/presentation/routes/navigation_service.dart';
import '../../../core/utils/ext/build_context_ext.dart';
import '../../../core/utils/notifications/firebase_messaging_service.dart';
import '../../../injection.dart';
import '../../account/presentation/blocs/account/account_bloc.dart';
import '../data/notification_api.dart';
import 'blocs/push/push_bloc.dart';
import 'notification_inbox.dart';
import 'push_alerts.dart';

class PushHost extends StatefulWidget {
  const PushHost({
    super.key,
    required this.child,
    required this.platform,
    this.alerts,
  });
  final PushAlerts? alerts;
  final Widget child;
  final String platform;

  @override
  State<PushHost> createState() => _PushHostState();
}

class _PushHostState extends State<PushHost> with WidgetsBindingObserver {
  late final PushBloc _push;
  late final PushAlerts _alerts = widget.alerts ?? PushAlerts();
  late final Future<bool> _alertsReady;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  PushDestination? _pending;
  int? _lastBadge;

  Future<void> _syncBadge() async {
    if (widget.platform != 'ios') return;
    final count = _push.enabled ? _push.unreadCount : 0;
    if (count == null || count == _lastBadge) return;
    _lastBadge = count;
    try {
      await const MethodChannel(
        'one11.dev/badge',
      ).invokeMethod<void>('set', count);
    } on Exception {
      _lastBadge = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _push = PushBloc(
      auth: getIt<AuthBloc>(),
      api: NotificationApi(getIt<Dio>(), widget.platform),
      messaging: getIt<FirebaseMessagingService>(),
      prefs: getIt<SharedPreferences>(),
      currentUser: () async {
        final account = getIt<AccountBloc>();
        try {
          final completed = account.stream
              .where(
                (state) =>
                    state is AccountSuccessful || state is AccountFailure,
              )
              .take(1)
              .drain<void>();
          account.add(AccountRequested());
          await completed;
          return account.state.data?.userId;
        } finally {
          await account.close();
        }
      },
    );
    getIt.registerSingleton<PushBloc>(_push);
    WidgetsBinding.instance.addObserver(this);
    _subscriptions.add(_push.stream.listen((_) => _deliverPending()));
    _alertsReady = _initializeAlerts();
    _push.start();
    if (_push.auth.state == AuthStatus.authenticated) {
      unawaited(_push.refreshInbox());
    }
    _subscriptions.add(
      _push.auth.stream.listen((state) {
        if (state == AuthStatus.unauthenticated) _pending = null;
        if (state == AuthStatus.authenticated) unawaited(_push.refreshInbox());
      }),
    );
    _subscriptions.add(
      _push.messaging.foregroundMessages.listen(
        _foreground,
        onError: (Object _) {},
      ),
    );
    _subscriptions.add(
      _push.messaging.openedMessages.listen(_opened, onError: (Object _) {}),
    );
    unawaited(_initial());
  }

  Future<bool> _initializeAlerts() async {
    try {
      if (widget.platform == 'ios') {
        await _push.messaging.useLocalForegroundAlerts();
      }
      await _alerts.initialize(_openDestination);
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> _initial() async {
    try {
      final message = await _push.messaging.initialMessage();
      if (mounted && message != null) _opened(message);
    } on Exception {
      // Missing launch data must not block app startup.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_push.restore());
      unawaited(_push.refreshInbox());
      _deliverPending();
    }
  }

  void _opened(RemoteMessage message) =>
      _openDestination(PushDestination.fromData(message.data));

  void _openDestination(PushDestination destination) {
    if (!mounted || _push.auth.state == AuthStatus.unauthenticated) return;
    _pending = destination;
    if (destination != PushDestination.chat && destination.generalId == null) {
      unawaited(_push.refreshInbox(reload: false));
    }
    _deliverPending();
  }

  void _deliverPending() {
    unawaited(_syncBadge());
    if (!_push.enabled || _pending == null) return;
    final revision = _push.auth.revision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_push.enabled || revision != _push.auth.revision) return;
      final destination = _pending;
      final context =
          getIt<AppRouter>().navigatorKey.currentState?.overlay?.context;
      if (context == null || destination == null) return;
      _pending = null;
      unawaited(
        NotificationInbox.show(context, _push, destination: destination),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _foreground(RemoteMessage message) async {
    if (!mounted) return;
    final refresh =
        PushDestination.fromData(message.data) == PushDestination.chat
        ? null
        : _push.refreshInbox();
    if (!_push.enabled) return;
    final alert = PushAlert.fromMessage(message);
    if (alert == null) return;
    final revision = _push.auth.revision;
    bool active() =>
        mounted && _push.enabled && revision == _push.auth.revision;
    if (await _alertsReady && active()) {
      try {
        // Use the authenticated count where Android supports numeric notification
        // badges. A slow count request must not delay delivery while offline.
        if (widget.platform == 'android' &&
            refresh != null &&
            alert.count == null) {
          await refresh.timeout(
            const Duration(milliseconds: 350),
            onTimeout: () {},
          );
          if (!active()) return;
          await _alerts.show(
            PushAlert(
              alert.title,
              alert.body,
              alert.destination,
              alert.id,
              count: _push.unreadCount,
            ),
          );
        } else {
          await _alerts.show(alert);
        }
        return;
      } on Exception {
        // Keep a generic in-app fallback if the native plugin is unavailable.
      }
    }
    if (!active()) return;
    final context =
        getIt<AppRouter>().navigatorKey.currentState?.overlay?.context;
    if (context == null || !context.mounted) return;
    final destination = alert.destination;
    final l = context.l10n;
    getIt<NavigationService>().messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.push_new),
          action: SnackBarAction(
            label: l.push_open,
            onPressed: () {
              if (mounted &&
                  context.mounted &&
                  _push.enabled &&
                  revision == _push.auth.revision) {
                unawaited(
                  NotificationInbox.show(
                    context,
                    _push,
                    destination: destination,
                  ),
                );
              }
            },
          ),
        ),
      );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final stream in _subscriptions) {
      unawaited(stream.cancel());
    }
    if (getIt.isRegistered<PushBloc>(instance: _push)) {
      getIt.unregister<PushBloc>(instance: _push);
    }
    unawaited(_push.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
