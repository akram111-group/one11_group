part of 'citizenship_country_details_bloc.dart';

sealed class CitizenshipCountryDetailsEvent {
  const CitizenshipCountryDetailsEvent();
}

final class CitizenshipCountryDetailsFetchRequested
    extends CitizenshipCountryDetailsEvent {
  const CitizenshipCountryDetailsFetchRequested({required this.countryId});
  final String countryId;
}
