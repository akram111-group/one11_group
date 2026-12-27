part of 'sign_in_bloc.dart';

sealed class SignInState {
  const SignInState([this.data]);

  final SignInResult? data;
  Failure? get failure => null;
}

final class SignInInitial extends SignInState {
  const SignInInitial();
}

final class SignInLoading extends SignInState {
  const SignInLoading([super.data]);
}

final class SignInSuccessful extends SignInState {
  const SignInSuccessful(SignInResult super.data);
}

final class SignInFailure extends SignInState {
  const SignInFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
