part of 'account_security_bloc.dart';

sealed class AccountSecurityEvent {}

final class AccountSecurityPasswordChangeRequested
    extends AccountSecurityEvent {
  AccountSecurityPasswordChangeRequested(this.input);
  final PasswordChange input;
}

final class AccountSecurityPinChangeRequested extends AccountSecurityEvent {
  AccountSecurityPinChangeRequested(this.current, this.replacement);
  final SafetyBoxPin current;
  final SafetyBoxPin replacement;
}

final class AccountSecurityResetConfirmed extends AccountSecurityEvent {
  AccountSecurityResetConfirmed(
    this.token, {
    required this.reason,
    required this.sessionRevision,
  });
  final PinResetToken token;
  final String reason;
  final int sessionRevision;
}
