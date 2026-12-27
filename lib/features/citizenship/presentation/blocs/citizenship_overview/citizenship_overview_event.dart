part of 'citizenship_overview_bloc.dart';

sealed class CitizenshipOverviewEvent {
  const CitizenshipOverviewEvent();
}

final class CitizenshipOverviewFetchRequested extends CitizenshipOverviewEvent {
  const CitizenshipOverviewFetchRequested();
}
