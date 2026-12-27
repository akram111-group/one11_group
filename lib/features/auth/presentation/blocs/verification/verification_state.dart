part of 'verification_bloc.dart';

sealed class VerificationState {
  const VerificationState([this.data]);

  final SignInResult? data;
  Failure? get failure => null;
}

final class VerificationInitial extends VerificationState {
  const VerificationInitial();
}

final class VerificationLoading extends VerificationState {
  const VerificationLoading([super.data]);
}

final class VerificationSuccessful extends VerificationState {
  const VerificationSuccessful(SignInResult super.data);
}

final class VerificationFailure extends VerificationState {
  const VerificationFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
