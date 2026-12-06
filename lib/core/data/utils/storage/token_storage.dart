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
  Future<void> _pending = Future.value();

  Future<T> _ordered<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<SessionTokens?> read() => _ordered(() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    try {
      final tokens = SessionTokens.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
      if (tokens.accessToken.trim().isEmpty) {
        await _storage.delete(key: _key);
        return null;
      }
      return tokens;
    } on FormatException {
      await _storage.delete(key: _key);
      return null;
    } on TypeError {
      await _storage.delete(key: _key);
      return null;
    }
  });

  Future<void> save(SessionTokens tokens) => _ordered(
    () => _storage.write(key: _key, value: jsonEncode(tokens.toJson())),
  );

  /// Remove only this application's session; retain language/theme preferences.
  Future<void> clear() => _ordered(() => _storage.delete(key: _key));
}
