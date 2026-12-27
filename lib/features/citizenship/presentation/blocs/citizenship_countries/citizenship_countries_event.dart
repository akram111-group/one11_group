part of 'citizenship_countries_bloc.dart';

sealed class CitizenshipCountriesEvent {
  const CitizenshipCountriesEvent();
}

final class CitizenshipCountriesFetchRequested
    extends CitizenshipCountriesEvent {
  const CitizenshipCountriesFetchRequested();
}
