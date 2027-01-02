part of 'account_bloc.dart';

sealed class AccountState {
  const AccountState([this.data]);

  final AccountOverview? data;
  Failure? get failure => null;
}

final class AccountInitial extends AccountState {
  const AccountInitial();
}

final class AccountLoading extends AccountState {
  const AccountLoading([super.data]);
}

final class AccountSuccessful extends AccountState {
  const AccountSuccessful(AccountOverview super.data);
}

final class AccountFailure extends AccountState {
  const AccountFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
