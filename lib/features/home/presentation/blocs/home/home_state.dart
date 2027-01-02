part of 'home_bloc.dart';

sealed class HomeState {
  const HomeState([this.data]);

  final HomeOverview? data;
  Failure? get failure => null;
}

final class HomeInitial extends HomeState {
  const HomeInitial();
}

final class HomeLoading extends HomeState {
  const HomeLoading([super.data]);
}

final class HomeSuccessful extends HomeState {
  const HomeSuccessful(HomeOverview super.data);
}

final class HomeFailure extends HomeState {
  const HomeFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
