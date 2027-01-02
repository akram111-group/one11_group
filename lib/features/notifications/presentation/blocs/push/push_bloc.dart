import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../../core/utils/notifications/firebase_messaging_service.dart';
import '../../../data/notification_api.dart';
import '../../../data/notification_preference.dart';
import '../../../data/notifications_repository.dart';
import '../unread_count/notification_unread_count_bloc.dart';

part 'push_event.dart';
part 'push_state.dart';

/// Device opt-in is scoped to the current account. The FCM token stays in the SDK.
class PushBloc extends Bloc<PushEvent, PushState> {
  PushBloc({
    required this.auth,
    required this.api,
    required this.messaging,
    required this.prefs,
    required this.currentUser,
  }) : super(const PushState()) {
    on<GeneralNotificationOpened>(_onGeneralOpened);
    on<PushRestoreRequested>(_onRestoreRequested);
    on<PushPreferenceChanged>(_onPreferenceChanged);
    on<_PushRegistrationChanged>(_onRegistrationChanged);
  }

  final _pendingReads = <(int, String)>{};

  Future<void> _onGeneralOpened(
    GeneralNotificationOpened event,
    Emitter<PushState> emit,
  ) async {
    final key = (event.revision, event.id);
    if (!_current(event.revision) ||
        PushDestination.recordId(event.id) == null ||
        !_pendingReads.add(key)) {
      return;
    }
    try {
      final result = await notificationsRepository.markGeneralRead(
        event.revision,
        event.id,
      );
      if (_current(event.revision) && !emit.isDone) {
        await refreshInbox(reload: result.isRight());
      }
    } finally {
      _pendingReads.remove(key);
    }
  }

  Future<void> _onRestoreRequested(
    PushRestoreRequested event,
    Emitter<PushState> emit,
  ) async {
    final result = await _restore(event.revision);
    if (!emit.isDone) emit(_snapshot);
    event.result.complete(result);
  }

  void _onRegistrationChanged(
    _PushRegistrationChanged event,
    Emitter<PushState> emit,
  ) => emit(_snapshot);

  PushState get _snapshot => PushState(
    userId: enabled ? _user : null,
    revision: auth.revision,
    busy: _busy,
    unreadCount: unreadCount,
  );

  void _registrationChanged() {
    if (!_closed && !isClosed) add(_PushRegistrationChanged());
  }

  final AuthBloc auth;
  final NotificationApi api;
  final FirebaseMessagingService messaging;
  final SharedPreferences prefs;
  final Future<int?> Function() currentUser;
  static const _deviceKey = 'one11.dev.push.installation';
  static const _ownerKey = 'one11.dev.push.owner';
  static bool hasOptIn(SharedPreferences prefs) =>
      (prefs.getInt(_ownerKey) ?? 0) > 0;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  Future<void> _pending = Future.value();
  bool _closed = false;
  int? _revision;
  int? _user;
  int? _syncingRevision;
  int? _profileRevision;
  String? _latestRefresh;
  bool _retryRegistration = false;
  bool _leaving = false;
  bool _busy = false;

  // Inbox access is independent of the device's permission to show alerts.
  late final notificationsRepository = NotificationsRepository(api: api);
  late final unread = NotificationUnreadCountBloc(
    api: api,
    isCurrent: _current,
  );
  int? get unreadCount =>
      unread.state.revision == auth.revision && _current(auth.revision)
      ? unread.state.count
      : null;

  Future<void> refreshInbox({bool reload = true}) async {
    final revision = auth.revision;
    if (!_current(revision)) return;
    final previous = unreadCount;
    final event = NotificationUnreadCountRequested(revision, reload: reload);
    unread.add(event);
    await event.completed.future;
    if (_current(revision) && unreadCount != previous) _registrationChanged();
  }

  bool get busy => _busy;
  bool get enabled =>
      _revision == auth.revision &&
      _user != null &&
      auth.state == AuthStatus.authenticated &&
      !_leaving;
  bool enabledFor(int? user) => enabled && user == _user;
  bool _current(int revision) =>
      !_closed &&
      !_leaving &&
      auth.state == AuthStatus.authenticated &&
      auth.revision == revision;

  Future<PushResult> _queue(Future<PushResult> Function() work) {
    final result = _pending.then((_) async {
      if (_closed) return PushResult.cancelled;
      try {
        return await work();
      } on Exception {
        return PushResult.failed;
      }
    });
    _pending = result.then<void>((_) {});
    return result;
  }

  void start() {
    _subscriptions.add(
      auth.stream.listen((state) {
        if (state == AuthStatus.authenticated) {
          _leaving = false;
          unawaited(restore());
        } else {
          unread.add(NotificationUnreadCountCleared());
          _forget();
        }
      }),
    );
    _subscriptions.add(
      auth.sessionEnded.listen((_) {
        if (_leaving || !prefs.containsKey(_ownerKey)) return;
        unawaited(
          _queue(() async {
            if (prefs.containsKey(_ownerKey)) {
              await prefs.remove(_ownerKey);
              await _discardToken();
            }
            return PushResult.success;
          }),
        );
      }),
    );
    _subscriptions.add(
      messaging.tokenRefresh.listen((token) {
        final revision = auth.revision;
        if (token.isEmpty || !_current(revision)) return;
        if (_syncingRevision == revision) {
          _latestRefresh = token;
          return;
        }
        if (!enabled) return;
        final user = _user!;
        unawaited(
          _queue(() async {
            if (!enabledFor(user) || !_current(revision)) {
              return PushResult.cancelled;
            }
            return _syncToken(revision, user, token: token);
          }),
        );
      }, onError: (Object _) {}),
    );
    if (auth.state == AuthStatus.authenticated) unawaited(restore());
  }

  Future<PushResult> restore() {
    if (!_current(auth.revision) || _busy) {
      return Future.value(PushResult.cancelled);
    }
    final event = PushRestoreRequested(auth.revision);
    add(event);
    return event.result.future;
  }

  Future<PushResult> _restore(int revision) {
    if (!_current(revision) || _busy) return Future.value(PushResult.cancelled);
    return _queue(() async {
      final owner = prefs.getInt(_ownerKey);
      if (!_current(revision) || owner == null) return PushResult.cancelled;
      if (!enabledFor(owner)) {
        final user = await currentUser();
        if (!_current(revision) || user == null) return PushResult.cancelled;
        if (owner != user) {
          _forget();
          await prefs.remove(_ownerKey);
          await _discardToken();
          return PushResult.cancelled;
        }
      }
      final settings = await messaging.settings();
      if (!_current(revision)) return PushResult.cancelled;
      if (!_allowed(settings) || !prefs.notificationsWanted(owner)) {
        _forget();
        await prefs.saveNotificationsWanted(owner, false);
        try {
          return await _remove(revision);
        } on Exception {
          // Permission was revoked outside the app. Don't restore this opt-in.
          await prefs.remove(_ownerKey);
          await _discardToken();
          return PushResult.failed;
        }
      }
      if (enabledFor(owner) && !_retryRegistration) return PushResult.success;
      return _syncToken(revision, owner);
    });
  }

  bool _allowed(NotificationSettings settings) =>
      settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional;

  /// Only opening a signed-in profile may initiate first-time setup.
  /// Background restores and inbox reads must never show permission prompts.
  Future<PushResult> applyProfileDefault(int user) {
    final revision = auth.revision;
    if (user <= 0 ||
        !_current(revision) ||
        _busy ||
        _profileRevision == revision ||
        prefs.containsKey(_ownerKey) ||
        !prefs.notificationsWanted(user)) {
      return Future.value(PushResult.cancelled);
    }
    _profileRevision = revision;
    final event = PushPreferenceChanged(revision, user, true, automatic: true);
    add(event);
    return event.result.future;
  }

  Future<PushResult> setEnabled(int user, bool value) {
    if (user <= 0 || !_current(auth.revision) || _busy) {
      return Future.value(PushResult.cancelled);
    }
    final event = PushPreferenceChanged(auth.revision, user, value);
    add(event);
    return event.result.future;
  }

  Future<void> _onPreferenceChanged(
    PushPreferenceChanged event,
    Emitter<PushState> emit,
  ) async {
    final revision = event.revision;
    if (event.userId <= 0 || !_current(revision) || _busy) {
      event.result.complete(PushResult.cancelled);
      return;
    }
    _busy = true;
    emit(_snapshot);
    try {
      final result = await _queue(() async {
        if (!_current(revision)) return PushResult.cancelled;
        final user = event.userId;
        if (!event.enabled) {
          final removed = await _remove(revision);
          if (!await prefs.saveNotificationsWanted(user, false)) {
            return PushResult.failed;
          }
          return removed;
        }
        if (event.automatic &&
            (prefs.containsKey(_ownerKey) ||
                !prefs.notificationsWanted(user))) {
          return PushResult.cancelled;
        }
        var settings = event.automatic ? await messaging.settings() : null;
        if (!_current(revision)) return PushResult.cancelled;
        if (settings == null ||
            settings.authorizationStatus == AuthorizationStatus.notDetermined ||
            (api.platform == 'android' && !_allowed(settings))) {
          settings = await messaging.requestPermission();
        }
        if (!_current(revision)) return PushResult.cancelled;
        if (!_allowed(settings)) {
          await prefs.saveNotificationsWanted(user, false);
          return PushResult.denied;
        }
        final result = await _syncToken(
          revision,
          user,
          report: !event.automatic,
        );
        if (result == PushResult.success && _current(revision)) {
          await prefs.saveNotificationsWanted(user, true);
        }
        return result;
      });
      event.result.complete(result);
    } finally {
      _busy = false;
      if (!emit.isDone) emit(_snapshot);
    }
  }

  Future<PushResult> _syncToken(
    int revision,
    int user, {
    String? token,
    bool report = false,
  }) async {
    // The SDK can rotate a token during getToken or the registration POST.
    // Keep only the newest event within this serialized, authorized operation.
    _syncingRevision = revision;
    try {
      if (token == null && api.platform == 'ios') {
        // Apple may deliver the APNs token shortly after permission is granted.
        for (var attempt = 0; attempt < 6; attempt++) {
          if (!_current(revision)) return PushResult.cancelled;
          if ((await messaging.apnsToken())?.isNotEmpty == true) break;
          if (attempt == 5) return PushResult.unavailable;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      if (!_current(revision)) return PushResult.cancelled;
      token ??= await messaging.token().timeout(const Duration(seconds: 12));
      final first = _latestRefresh ?? token;
      if (first == null || first.isEmpty) {
        if (report) _report(revision, SetupStage.noToken);
        return PushResult.unavailable;
      }
      String currentToken = first;
      while (_current(revision)) {
        _latestRefresh = null;
        final result = await _register(
          revision,
          user,
          currentToken,
          report: report,
        );
        final next = _latestRefresh;
        if (result != PushResult.success ||
            next == null ||
            next == currentToken) {
          return result;
        }
        currentToken = next;
      }
      return PushResult.cancelled;
    } on Exception {
      if (report) _report(revision, SetupStage.fetchFailed);
      return PushResult.unavailable;
    } finally {
      _syncingRevision = null;
      _latestRefresh = null;
    }
  }

  Future<String> _installation() async {
    final saved = prefs.getString(_deviceKey);
    if (saved != null && saved.isNotEmpty) return saved;
    final random = Random.secure();
    final id =
        'flutter-dev-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
    if (!await prefs.setString(_deviceKey, id)) {
      throw const FormatException('Installation unavailable');
    }
    return id;
  }

  Future<PushResult> _register(
    int revision,
    int user,
    String token, {
    bool report = false,
  }) async {
    final id = await _installation();
    if (!_current(revision)) return PushResult.cancelled;
    final confirmed = prefs.getInt(_ownerKey) == user;
    try {
      await api.register(revision, id, token);
      if (!_current(revision)) {
        if (!confirmed) await _discardToken();
        return PushResult.cancelled;
      }
      if (!confirmed && !await prefs.setInt(_ownerKey, user)) {
        await _remove(revision);
        return PushResult.failed;
      }
      if (!_current(revision)) {
        if (!confirmed) {
          await prefs.remove(_ownerKey);
          await _discardToken();
        }
        return PushResult.cancelled;
      }
      _remember(revision, user, retry: false);
      return PushResult.success;
    } on Exception catch (error) {
      if (!_current(revision)) {
        if (!confirmed) await _discardToken();
        return PushResult.cancelled;
      }
      if (report) {
        _report(
          revision,
          SetupStage.registerFailed,
          error is DioException ? error.response?.statusCode : null,
        );
      }
      if (confirmed && _transient(error)) {
        _remember(revision, user, retry: true);
        return PushResult.failed;
      }
      if (enabledFor(user)) _forget();
      await _discardToken();
      return PushResult.failed;
    }
  }

  bool _transient(Exception error) {
    if (error is TimeoutException) return true;
    if (error is! DioException) return false;
    final status = error.response?.statusCode ?? 0;
    return switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => true,
      _ => status == 408 || status == 429 || status >= 500,
    };
  }

  void _remember(int revision, int user, {required bool retry}) {
    _revision = revision;
    _user = user;
    _retryRegistration = retry;
    _registrationChanged();
  }

  void _report(int revision, SetupStage stage, [int? status]) {
    if (!_current(revision)) return;
    unawaited(
      api.diagnostic(revision, stage, status: status).catchError((Object _) {}),
    );
  }

  void _forget() {
    _revision = null;
    _user = null;
    _retryRegistration = false;
    _registrationChanged();
  }

  Future<void> _discardToken() async {
    try {
      await messaging.deleteToken().timeout(const Duration(seconds: 3));
    } on Exception {
      // Server-side removal is authoritative when the SDK is offline.
    }
  }

  Future<PushResult> _remove(int revision) async {
    final id = prefs.getString(_deviceKey);
    if (id != null) await api.remove(revision, id);
    _forget();
    await prefs.remove(_ownerKey);
    await _discardToken();
    return PushResult.success;
  }

  // A failed network cleanup must never block local logout indefinitely.
  Future<void> beforeLogout() async {
    final revision = auth.revision;
    _leaving = true;
    _forget();
    await _queue(() async {
      final id = prefs.getString(_deviceKey);
      if (id == null || !prefs.containsKey(_ownerKey)) {
        return PushResult.success;
      }
      try {
        await api.remove(revision, id).timeout(const Duration(seconds: 4));
      } on Exception {
        // Invalidate the local token even after a 401 or failed removal.
      } finally {
        await prefs.remove(_ownerKey);
        await _discardToken();
      }
      return PushResult.success;
    }).timeout(const Duration(seconds: 8), onTimeout: () => PushResult.failed);
  }

  @override
  Future<void> close() async {
    _closed = true;
    await Future.wait([
      for (final subscription in _subscriptions) subscription.cancel(),
      unread.close(),
      super.close(),
    ]);
  }
}
