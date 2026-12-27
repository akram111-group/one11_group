part of 'sign_in_bloc.dart';

sealed class SignInEvent {}

final class SignInRequested extends SignInEvent {
  SignInRequested(this.credentials);
  final SignInCredentials credentials;
}

final class SignInWithUaePassRequested extends SignInEvent {}

final class SignInReset extends SignInEvent {}
