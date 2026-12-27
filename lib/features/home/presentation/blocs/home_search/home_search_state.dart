part of 'home_search_bloc.dart';

sealed class HomeSearchState {
  const HomeSearchState([this.data]);

  final HomeServicePage? data;
  Failure? get failure => null;
}

final class HomeSearchInitial extends HomeSearchState {
  const HomeSearchInitial();
}

final class HomeSearchLoading extends HomeSearchState {
  const HomeSearchLoading([super.data]);
}

final class HomeSearchSuccessful extends HomeSearchState {
  const HomeSearchSuccessful(HomeServicePage super.data);
}

final class HomeSearchFailure extends HomeSearchState {
  const HomeSearchFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
