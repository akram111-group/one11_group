part of 'logout_bloc.dart';

sealed class LogoutState {
  const LogoutState([this.data]);

  final Unit? data;
  Failure? get failure => null;
}

final class LogoutInitial extends LogoutState {
  const LogoutInitial();
}

final class LogoutLoading extends LogoutState {
  const LogoutLoading([super.data]);
}

final class LogoutSuccessful extends LogoutState {
  const LogoutSuccessful(Unit super.data);
}

final class LogoutFailure extends LogoutState {
  const LogoutFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
