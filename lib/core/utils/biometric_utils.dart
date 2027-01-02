import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

enum DeviceConfirmation {
  verified,
  noScreenLock,
  cancelled,
  unavailable,
  lockedOut,
  failed;

  bool get permitsPinReset => this == verified || this == noScreenLock;
}

@lazySingleton
class BiometricUtils {
  BiometricUtils(this._auth);
  final LocalAuthentication _auth;
  Future<bool> get isAvailable async =>
      await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
  Future<bool> authenticate({required String localizedReason}) =>
      _auth.authenticate(localizedReason: localizedReason, biometricOnly: true);

  /// Let the OS offer biometrics or its own device credential prompt.
  /// A missing screen lock is distinct from a failed or cancelled check.
  Future<DeviceConfirmation> confirmDeviceOwner(String reason) async {
    try {
      return await _auth.authenticate(
            localizedReason: reason,
            biometricOnly: false,
          )
          ? DeviceConfirmation.verified
          : DeviceConfirmation.failed;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.userRequestedFallback ||
        LocalAuthExceptionCode.systemCanceled => DeviceConfirmation.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => DeviceConfirmation.lockedOut,
        LocalAuthExceptionCode.noCredentialsSet =>
          DeviceConfirmation.noScreenLock,
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled =>
          DeviceConfirmation.unavailable,
        _ => DeviceConfirmation.failed,
      };
    } on MissingPluginException {
      return DeviceConfirmation.unavailable;
    } on Exception {
      return DeviceConfirmation.failed;
    }
  }

  Future<bool> cancel() => _auth.stopAuthentication();
}
