part of 'home_statistics_bloc.dart';

sealed class HomeStatisticsState {
  const HomeStatisticsState(this.items);
  final List<HomeStatistic> items;
}

final class HomeStatisticsInitial extends HomeStatisticsState {
  const HomeStatisticsInitial() : super(const []);
}

final class HomeStatisticsLoading extends HomeStatisticsState {
  const HomeStatisticsLoading(super.items);
}

final class HomeStatisticsFailure extends HomeStatisticsState {
  const HomeStatisticsFailure(super.items);
}

final class HomeStatisticsSuccessful extends HomeStatisticsState {
  const HomeStatisticsSuccessful(super.items, this.saved);
  final int saved;
}
