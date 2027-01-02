import '../../../gen/localizations_generated/l10n.dart';
import '../biometric_utils.dart';

extension DeviceConfirmationMessage on DeviceConfirmation {
  String? resetMessage(AppLocalizations l) => switch (this) {
    DeviceConfirmation.unavailable => l.security_reset_biometric_unavailable,
    DeviceConfirmation.lockedOut => l.security_reset_biometric_locked,
    DeviceConfirmation.failed => l.security_reset_biometric_failed,
    DeviceConfirmation.cancelled ||
    DeviceConfirmation.noScreenLock ||
    DeviceConfirmation.verified => null,
  };
}
