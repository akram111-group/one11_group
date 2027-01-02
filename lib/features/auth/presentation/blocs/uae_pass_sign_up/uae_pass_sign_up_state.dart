part of 'uae_pass_sign_up_bloc.dart';

sealed class UaePassSignUpState {
  const UaePassSignUpState([this.data]);

  final RegistrationResult? data;
  Failure? get failure => null;
}

final class UaePassSignUpInitial extends UaePassSignUpState {
  const UaePassSignUpInitial();
}

final class UaePassSignUpLoading extends UaePassSignUpState {
  const UaePassSignUpLoading([super.data]);
}

final class UaePassSignUpSuccessful extends UaePassSignUpState {
  const UaePassSignUpSuccessful(RegistrationResult super.data);
}

final class UaePassSignUpFailure extends UaePassSignUpState {
  const UaePassSignUpFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
