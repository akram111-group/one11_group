part of 'uae_pass_sign_up_bloc.dart';

sealed class UaePassSignUpEvent {}

final class UaePassSignUpRequested extends UaePassSignUpEvent {
  UaePassSignUpRequested(this.details);
  final UaePassSignUpDetails details;
}
