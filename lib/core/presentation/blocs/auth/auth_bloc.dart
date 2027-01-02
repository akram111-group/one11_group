import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../data/models/session_tokens.dart';
import '../../../domain/entities/failures.dart';
import '../../../data/utils/storage/token_storage.dart';

part 'auth_event.dart';
part 'auth_state.dart';

@lazySingleton
class AuthBloc extends Bloc<AuthEvent, AuthStatus> {
  AuthBloc({required this.storage}) : super(AuthStatus.unknown) {
    on<AuthRestoreRequested>(_onRestoreRequested);
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthSessionLocked>(_onSessionLocked);
    on<AuthExpiryRequested>(_onExpiryRequested);
  }

  void _onSessionLocked(AuthSessionLocked event, Emitter<AuthStatus> emit) {
    if (event.revision == revision) emit(AuthStatus.unauthenticated);
    event.result.complete();
  }

  // Forward secure-storage failures to the requesting guard or login flow.
  Future<void> _complete<T>(
    Completer<T> result,
    Future<T> Function() work,
  ) async {
    try {
      result.complete(await work());
    } catch (error, trace) {
      result.completeError(error, trace);
    }
  }

  final TokenStorage storage;
  int _revision = 0;
  int get revision => _revision;

  // A lock and a sign-out both block private UI. Only the latter should
  // invalidate device registrations, even when already locked.
  final _sessionEnded = StreamController<void>.broadcast();
  Stream<void> get sessionEnded => _sessionEnded.stream;

  Future<void> restore() {
    final event = AuthRestoreRequested(revision);
    add(event);
    return event.result.future;
  }

  // Reserve revisions before queueing so a stale response cannot invalidate
  // credentials while a newer sign-in or sign-out is waiting to run.
  Future<bool> signIn(SessionTokens tokens) async {
    if (tokens.accessToken.trim().isEmpty || tokens.isExpired) {
      throw ArgumentError('A nonempty, unexpired access token is required');
    }
    final event = AuthSignInRequested(++_revision, tokens);
    add(event);
    return event.result.future;
  }

  Future<Failure?> saveSession(SessionTokens tokens) async {
    try {
      if (await signIn(tokens)) return null;
      return const ServerFailure(errorCode: ServerErrorCode.cancelled);
    } on Exception {
      return const CacheFailure();
    }
  }

  Future<void> signOut() {
    final event = AuthSignOutRequested(++_revision);
    add(event);
    return event.result.future;
  }

  Future<void> lockSavedSession() async {
    ++_revision;
    storage.lockBiometrics();
    if (isClosed) return;
    final event = AuthSessionLocked(revision);
    add(event);
    await event.result.future;
  }

  Future<void> expireIfCurrent(int revision, String accessToken) {
    final event = AuthExpiryRequested(revision, accessToken);
    add(event);
    return event.result.future;
  }

  @override
  @disposeMethod
  Future<void> close() async {
    unawaited(_sessionEnded.close());
    await super.close();
  }

  Future<void> _onRestoreRequested(
    AuthRestoreRequested event,
    Emitter<AuthStatus> emit,
  ) => _complete(event.result, () async {
    final session = await storage.readSession();
    if (event.revision != _revision || emit.isDone) return;
    final active = session.tokens?.isExpired == false;
    if (!active && !session.locked) _sessionEnded.add(null);
    emit(active ? AuthStatus.authenticated : AuthStatus.unauthenticated);
  });

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthStatus> emit,
  ) => _complete(event.result, () async {
    await storage.save(event.tokens);
    if (event.revision != _revision || emit.isDone) return false;
    emit(AuthStatus.authenticated);
    return true;
  });

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthStatus> emit,
  ) => _complete(event.result, () async {
    await storage.clear();
    if (event.revision != _revision || emit.isDone) return;
    _sessionEnded.add(null);
    emit(AuthStatus.unauthenticated);
  });

  Future<void> _onExpiryRequested(
    AuthExpiryRequested event,
    Emitter<AuthStatus> emit,
  ) => _complete(event.result, () async {
    if (event.revision != revision) return;
    final current = await storage.read();
    if (!emit.isDone &&
        event.revision == revision &&
        current?.accessToken == event.accessToken) {
      await signOut();
    }
  });
}
