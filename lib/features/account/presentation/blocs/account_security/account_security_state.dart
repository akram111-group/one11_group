part of 'account_security_bloc.dart';

sealed class AccountSecurityState {
  const AccountSecurityState([this.data]);

  final Unit? data;
  Failure? get failure => null;
}

final class AccountSecurityInitial extends AccountSecurityState {
  const AccountSecurityInitial();
}

final class AccountSecurityLoading extends AccountSecurityState {
  const AccountSecurityLoading([super.data]);
}

final class AccountSecurityResetBlocked extends AccountSecurityState {
  const AccountSecurityResetBlocked(this.confirmation);
  final DeviceConfirmation confirmation;
}

final class AccountSecuritySuccessful extends AccountSecurityState {
  const AccountSecuritySuccessful(Unit super.data);
}

final class AccountSecurityFailure extends AccountSecurityState {
  const AccountSecurityFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
