import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';
import '../../../../core/data/utils/storage/token_storage.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../account/domain/repositories/account_repository.dart';

enum BiometricLoginResult {
  success,
  cancelled,
  unavailable,
  lockedOut,
  invalidSession,
  failed,
}

/// Matches mutant_biometrics: opt-in local unlock of a verified saved session.
/// No passwords, facial data, invented tokens or biometric backend are used.
@lazySingleton
class BiometricLoginService {
  BiometricLoginService(
    this._storage,
    this._localAuth,
    this._auth,
    this._account,
  );
  final TokenStorage _storage;
  final LocalAuthentication _localAuth;
  final AuthBloc _auth;
  final AccountRepository _account;
  bool _busy = false;

  Future<List<BiometricType>> availableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on LocalAuthException {
      return [];
    } on PlatformException {
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  Future<bool> isEnabled() async =>
      (await _storage.readForBiometrics())?.userId != null;
  Future<bool> canLogin() async {
    try {
      final saved = await _storage.readForBiometrics();
      return saved?.userId != null &&
          !saved!.tokens.isExpired &&
          (await availableBiometrics()).isNotEmpty;
    } on Exception {
      return false;
    }
  }

  Future<BiometricLoginResult> disable() async {
    if (_busy) return BiometricLoginResult.cancelled;
    _busy = true;
    try {
      final revision = _auth.revision;
      final storeRevision = _storage.biometricRevision;
      final saved = await _storage.readForBiometrics();
      if (_auth.state != AuthStatus.authenticated ||
          saved == null ||
          revision != _auth.revision ||
          !_storage.isSessionUnlocked(saved)) {
        return BiometricLoginResult.invalidSession;
      }
      return await _storage.configureBiometrics(
            expected: saved,
            revision: storeRevision,
            userId: null,
          )
          ? BiometricLoginResult.success
          : BiometricLoginResult.invalidSession;
    } on Exception {
      return BiometricLoginResult.failed;
    } finally {
      _busy = false;
    }
  }

  Future<BiometricLoginResult> enable(String reason) =>
      _authenticate(reason, enabling: true);
  Future<BiometricLoginResult> login(String reason) =>
      _authenticate(reason, enabling: false);

  Future<BiometricLoginResult> _authenticate(
    String reason, {
    required bool enabling,
  }) async {
    if (_busy) return BiometricLoginResult.cancelled;
    _busy = true;
    final revision = _auth.revision;
    final storeRevision = _storage.biometricRevision;
    bool current() =>
        _auth.revision == revision &&
        _storage.biometricRevision == storeRevision;
    var unlockedHere = false;
    try {
      final saved = await _storage.readForBiometrics();
      if (saved == null ||
          saved.tokens.isExpired ||
          !current() ||
          (enabling
              ? _auth.state != AuthStatus.authenticated ||
                    !_storage.isSessionUnlocked(saved)
              : saved.userId == null)) {
        return BiometricLoginResult.invalidSession;
      }
      int? userId;
      if (enabling) {
        final profile = await _account.getOverview();
        if (!current()) return BiometricLoginResult.invalidSession;
        if (profile.isLeft()) return BiometricLoginResult.failed;
        userId = profile.fold((_) => null, (value) => value.userId);
        if (userId == null || userId <= 0 || !current()) {
          return BiometricLoginResult.invalidSession;
        }
      }
      if ((await availableBiometrics()).isEmpty) {
        return BiometricLoginResult.unavailable;
      }
      if (!current()) return BiometricLoginResult.invalidSession;
      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
      if (!current()) return BiometricLoginResult.invalidSession;
      if (!authenticated) return BiometricLoginResult.cancelled;
      if (enabling) {
        return await _storage.configureBiometrics(
              expected: saved,
              revision: storeRevision,
              userId: userId,
            )
            ? BiometricLoginResult.success
            : BiometricLoginResult.invalidSession;
      }
      if (!await _storage.unlockBiometrics(saved, storeRevision) ||
          !current()) {
        return BiometricLoginResult.invalidSession;
      }
      unlockedHere = true;
      await _auth.restore();
      if (!current() || _auth.state != AuthStatus.authenticated) {
        return BiometricLoginResult.invalidSession;
      }
      // Sanctum must still accept the saved token, and the account must match.
      final profile = await _account.getOverview();
      if (!current()) return BiometricLoginResult.invalidSession;
      final valid = profile.fold(
        (_) => false,
        (value) => value.userId == saved.userId,
      );
      if (!valid) {
        final expired = profile.fold(
          (f) => f is ServerFailure && f.statusCode == 401,
          (_) => false,
        );
        return expired
            ? BiometricLoginResult.invalidSession
            : BiometricLoginResult.failed;
      }
      unlockedHere = false;
      return BiometricLoginResult.success;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled => BiometricLoginResult.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          BiometricLoginResult.lockedOut,
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled =>
          BiometricLoginResult.unavailable,
        _ => BiometricLoginResult.failed,
      };
    } on MissingPluginException {
      return BiometricLoginResult.unavailable;
    } on Exception {
      return BiometricLoginResult.failed;
    } finally {
      if (unlockedHere && current()) await _auth.lockSavedSession();
      _busy = false;
    }
  }
}
