part of 'password_recovery_bloc.dart';

sealed class PasswordRecoveryEvent {
  const PasswordRecoveryEvent();
}

final class PasswordRecoveryCodeRequested extends PasswordRecoveryEvent {
  const PasswordRecoveryCodeRequested({required this.destination});
  final SignInVerificationRequired destination;
}

final class PasswordRecoveryResendRequested extends PasswordRecoveryEvent {
  const PasswordRecoveryResendRequested();
}

final class PasswordRecoveryVerificationRequested
    extends PasswordRecoveryEvent {
  const PasswordRecoveryVerificationRequested({required this.code});
  final String code;
}

final class PasswordRecoveryChangeRequested extends PasswordRecoveryEvent {
  const PasswordRecoveryChangeRequested({
    required this.password,
    required this.confirmation,
  });
  final String password;
  final String confirmation;
}

final class PasswordRecoveryBackRequested extends PasswordRecoveryEvent {
  const PasswordRecoveryBackRequested();
}
