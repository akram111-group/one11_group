import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../data/models/session_tokens.dart';
import '../../../data/utils/storage/token_storage.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

@lazySingleton
class AuthCubit extends Cubit<AuthStatus> {
  AuthCubit(this._storage) : super(AuthStatus.unknown);
  final TokenStorage _storage;
  int _revision = 0;
  int get revision => _revision;

  // A lock and a sign-out both block private UI. Only the latter should
  // invalidate device registrations, even when already locked.
  final _sessionEnded = StreamController<void>.broadcast();
  Stream<void> get sessionEnded => _sessionEnded.stream;

  Future<void> restore() async {
    final revision = _revision;
    final session = await _storage.readSession();
    if (revision != _revision || isClosed) return;
    final active = session.tokens?.isExpired == false;
    if (!active && !session.locked) _sessionEnded.add(null);
    emit(active ? AuthStatus.authenticated : AuthStatus.unauthenticated);
  }

  /// Returns false when a newer session mutation supersedes this save.
  Future<bool> signIn(SessionTokens tokens) async {
    if (tokens.accessToken.trim().isEmpty || tokens.isExpired) {
      throw ArgumentError('A nonempty, unexpired access token is required');
    }
    final revision = ++_revision;
    await _storage.save(tokens);
    if (isClosed || revision != _revision) return false;
    emit(AuthStatus.authenticated);
    return true;
  }

  Future<void> signOut() async {
    final revision = ++_revision;
    await _storage.clear();
    if (isClosed || revision != _revision) return;
    _sessionEnded.add(null);
    emit(AuthStatus.unauthenticated);
  }

  /// Retain an enrolled saved token while closing local private access.
  void lockSavedSession() {
    ++_revision;
    _storage.lockBiometrics();
    if (!isClosed) emit(AuthStatus.unauthenticated);
  }

  /// Ignore an old response if the user has signed in since that request.
  Future<void> expireIfCurrent(int revision, String accessToken) async {
    if (_revision != revision) return;
    final current = await _storage.read();
    if (_revision == revision && current?.accessToken == accessToken) {
      await signOut();
    }
  }

  @override
  @disposeMethod
  Future<void> close() async {
    unawaited(_sessionEnded.close());
    await super.close();
  }
}
