part of 'verification_bloc.dart';

sealed class VerificationEvent {}

final class VerificationSubmitted extends VerificationEvent {
  VerificationSubmitted(this.code);
  final String code;
}

final class VerificationResendRequested extends VerificationEvent {}
