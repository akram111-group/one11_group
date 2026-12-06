import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

@lazySingleton
class BiometricUtils {
  BiometricUtils(this._auth);
  final LocalAuthentication _auth;
  Future<bool> get isAvailable async =>
      await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
  Future<bool> authenticate({required String localizedReason}) =>
      _auth.authenticate(localizedReason: localizedReason, biometricOnly: true);
  Future<bool> cancel() => _auth.stopAuthentication();
}
