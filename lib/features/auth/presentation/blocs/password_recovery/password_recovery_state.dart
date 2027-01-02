part of 'password_recovery_bloc.dart';

enum PasswordRecoveryStep { identity, verification, password }

sealed class PasswordRecoveryState {
  const PasswordRecoveryState(this.step, [this.destination]);
  final PasswordRecoveryStep step;
  final SignInVerificationRequired? destination;
}

final class PasswordRecoveryInitial extends PasswordRecoveryState {
  const PasswordRecoveryInitial() : super(PasswordRecoveryStep.identity);
}

final class PasswordRecoveryLoading extends PasswordRecoveryState {
  PasswordRecoveryLoading(PasswordRecoveryState previous)
    : super(previous.step, previous.destination);
}

final class PasswordRecoveryCodeSent extends PasswordRecoveryState {
  const PasswordRecoveryCodeSent(
    SignInVerificationRequired destination, {
    this.resent = false,
  }) : super(PasswordRecoveryStep.verification, destination);
  final bool resent;
}

final class PasswordRecoveryVerified extends PasswordRecoveryState {
  const PasswordRecoveryVerified(SignInVerificationRequired destination)
    : super(PasswordRecoveryStep.password, destination);
}

final class PasswordRecoverySuccessful extends PasswordRecoveryState {
  const PasswordRecoverySuccessful() : super(PasswordRecoveryStep.password);
}

final class PasswordRecoveryFailure extends PasswordRecoveryState {
  PasswordRecoveryFailure(this.failure, PasswordRecoveryState previous)
    : super(previous.step, previous.destination);
  final Failure failure;
}
