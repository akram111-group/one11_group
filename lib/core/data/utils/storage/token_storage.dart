import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import '../../models/session_tokens.dart';

@lazySingleton
class TokenStorage {
  TokenStorage(this._storage);
  final FlutterSecureStorage _storage;
  static const _key = 'one11_session_tokens';
  static const _biometricUserKey = 'biometricUserId';
  String? _unlockedToken;
  int _biometricRevision = 0;
  int get biometricRevision => _biometricRevision;
  Future<void> _pending = Future.value();

  Future<T> _ordered<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<BiometricSessionSnapshot?> _snapshot() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    try {
      final data = jsonDecode(value) as Map<String, dynamic>;
      final tokens = SessionTokens.fromJson(data);
      final userId = data[_biometricUserKey];
      if (data.containsKey(_biometricUserKey) &&
          (userId is! int || userId <= 0)) {
        throw const FormatException('Invalid biometric session');
      }
      if (tokens.accessToken.trim().isEmpty) {
        await _storage.delete(key: _key);
        return null;
      }
      return BiometricSessionSnapshot(tokens, userId as int?);
    } on FormatException {
      await _storage.delete(key: _key);
      return null;
    } on TypeError {
      await _storage.delete(key: _key);
      return null;
    }
  }

  /// Protected API callers cannot read an enrolled session before local unlock.
  Future<SessionTokens?> read() async => (await readSession()).tokens;

  /// Distinguish a temporary biometric gate from a missing or expired session
  /// without exposing the protected credentials.
  Future<({SessionTokens? tokens, bool locked})> readSession() => _ordered(
    () async {
      final saved = await _snapshot();
      if (saved != null && saved.userId != null && !isSessionUnlocked(saved)) {
        return (tokens: null, locked: !saved.tokens.isExpired);
      }
      return (tokens: saved?.tokens, locked: false);
    },
  );

  /// Only the biometric service uses this to prepare the system prompt.
  Future<BiometricSessionSnapshot?> readForBiometrics() => _ordered(_snapshot);
  bool isSessionUnlocked(BiometricSessionSnapshot saved) =>
      _unlockedToken == saved.tokens.accessToken && !saved.tokens.isExpired;

  void lockBiometrics() {
    ++_biometricRevision;
    _unlockedToken = null;
  }

  Future<void> save(SessionTokens tokens) {
    final revision = ++_biometricRevision;
    _unlockedToken = null;
    return _ordered(() async {
      // A new password/OTP session must not inherit another session's opt-in.
      await _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
      if (_biometricRevision == revision) _unlockedToken = tokens.accessToken;
    });
  }

  Future<bool> configureBiometrics({
    required BiometricSessionSnapshot expected,
    required int revision,
    required int? userId,
  }) => _ordered(() async {
    final current = await _snapshot();
    if (_biometricRevision != revision ||
        current == null ||
        current.tokens.accessToken != expected.tokens.accessToken ||
        !isSessionUnlocked(current) ||
        (userId != null && userId <= 0)) {
      return false;
    }
    final data = current.tokens.toJson();
    if (userId != null) data[_biometricUserKey] = userId;
    await _storage.write(key: _key, value: jsonEncode(data));
    if (_biometricRevision != revision) return false;
    ++_biometricRevision;
    return true;
  });

  Future<bool> unlockBiometrics(
    BiometricSessionSnapshot expected,
    int revision,
  ) => _ordered(() async {
    final current = await _snapshot();
    if (_biometricRevision != revision ||
        current == null ||
        current.userId == null ||
        current.userId != expected.userId ||
        current.tokens.isExpired ||
        current.tokens.accessToken != expected.tokens.accessToken) {
      return false;
    }
    _unlockedToken = current.tokens.accessToken;
    return true;
  });

  /// Remove only this application's session; retain language/theme preferences.
  Future<void> clear() {
    lockBiometrics();
    return _ordered(() => _storage.delete(key: _key));
  }
}

class BiometricSessionSnapshot {
  const BiometricSessionSnapshot(this.tokens, this.userId);
  final SessionTokens tokens;
  final int? userId;
  @override
  String toString() => 'BiometricSessionSnapshot(<redacted>)';
}
