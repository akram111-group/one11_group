part of 'biometric_access_bloc.dart';

sealed class BiometricAccessState {
  const BiometricAccessState();
}

final class BiometricAccessInitial extends BiometricAccessState {
  const BiometricAccessInitial();
}

final class BiometricAccessLoading extends BiometricAccessState {
  const BiometricAccessLoading();
}

final class BiometricAccessReady extends BiometricAccessState {
  const BiometricAccessReady(this.enabled, this.types);
  final bool enabled;
  final List<BiometricType> types;
}

final class BiometricAccessCompleted extends BiometricAccessState {
  const BiometricAccessCompleted(this.result);
  final BiometricLoginResult result;
}
