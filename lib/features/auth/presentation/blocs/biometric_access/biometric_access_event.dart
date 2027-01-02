part of 'biometric_access_bloc.dart';

sealed class BiometricAccessEvent {
  const BiometricAccessEvent();
}

final class BiometricAccessRequested extends BiometricAccessEvent {
  const BiometricAccessRequested({required this.forSignIn});
  final bool forSignIn;
}

final class BiometricLoginRequested extends BiometricAccessEvent {
  const BiometricLoginRequested({required this.reason});
  final String reason;
}

final class BiometricPreferenceRequested extends BiometricAccessEvent {
  const BiometricPreferenceRequested({
    required this.enable,
    required this.reason,
  });
  final bool enable;
  final String reason;
}
