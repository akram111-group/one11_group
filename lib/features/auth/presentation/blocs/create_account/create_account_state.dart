part of 'create_account_bloc.dart';

sealed class CreateAccountState {
  const CreateAccountState([this.data]);

  final RegistrationResult? data;
  Failure? get failure => null;
}

final class CreateAccountInitial extends CreateAccountState {
  const CreateAccountInitial();
}

final class CreateAccountLoading extends CreateAccountState {
  const CreateAccountLoading([super.data]);
}

final class CreateAccountSuccessful extends CreateAccountState {
  const CreateAccountSuccessful(RegistrationResult super.data);
}

final class CreateAccountFailure extends CreateAccountState {
  const CreateAccountFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
