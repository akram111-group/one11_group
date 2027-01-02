import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../data/services/biometric_login_service.dart';

String biometricLoginLabel(BuildContext context, List<BiometricType> types) {
  if (types.contains(BiometricType.face)) {
    return context.l10n.biometric_sign_in_face;
  }
  if (types.contains(BiometricType.fingerprint)) {
    return context.l10n.biometric_sign_in_fingerprint;
  }
  return context.l10n.biometric_sign_in;
}

String? biometricLoginError(
  BuildContext context,
  BiometricLoginResult result,
) => switch (result) {
  BiometricLoginResult.success || BiometricLoginResult.cancelled => null,
  BiometricLoginResult.unavailable => context.l10n.biometric_unavailable,
  BiometricLoginResult.lockedOut => context.l10n.biometric_locked_out,
  BiometricLoginResult.invalidSession => context.l10n.biometric_invalid_session,
  BiometricLoginResult.failed => context.l10n.biometric_failed,
};
