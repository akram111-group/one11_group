part of 'create_account_bloc.dart';

sealed class CreateAccountEvent {}

final class CreateAccountRequested extends CreateAccountEvent {
  CreateAccountRequested(this.details);
  final RegistrationDetails details;
}

final class CreateAccountWithUaePassRequested extends CreateAccountEvent {
  CreateAccountWithUaePassRequested({required this.acceptedTerms});
  final bool acceptedTerms;
}
