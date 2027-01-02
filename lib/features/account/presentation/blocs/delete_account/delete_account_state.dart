part of 'delete_account_bloc.dart';

sealed class DeleteAccountState {
  const DeleteAccountState([this.data]);

  final Unit? data;
  Failure? get failure => null;
}

final class DeleteAccountInitial extends DeleteAccountState {
  const DeleteAccountInitial();
}

final class DeleteAccountLoading extends DeleteAccountState {
  const DeleteAccountLoading([super.data]);
}

final class DeleteAccountSuccessful extends DeleteAccountState {
  const DeleteAccountSuccessful(Unit super.data);
}

final class DeleteAccountFailure extends DeleteAccountState {
  const DeleteAccountFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
