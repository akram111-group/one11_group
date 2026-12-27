part of 'citizenship_overview_bloc.dart';

sealed class CitizenshipOverviewState {
  const CitizenshipOverviewState([this.data]);

  final CitizenshipOverview? data;
  Failure? get failure => null;
}

final class CitizenshipOverviewInitial extends CitizenshipOverviewState {
  const CitizenshipOverviewInitial();
}

final class CitizenshipOverviewLoading extends CitizenshipOverviewState {
  const CitizenshipOverviewLoading([super.data]);
}

final class CitizenshipOverviewSuccessful extends CitizenshipOverviewState {
  const CitizenshipOverviewSuccessful(CitizenshipOverview super.data);
}

final class CitizenshipOverviewFailure extends CitizenshipOverviewState {
  const CitizenshipOverviewFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
