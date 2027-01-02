part of 'citizenship_country_details_bloc.dart';

sealed class CitizenshipCountryDetailsState {
  const CitizenshipCountryDetailsState([this.data]);

  final CitizenshipCountryDetail? data;
  Failure? get failure => null;
}

final class CitizenshipCountryDetailsInitial
    extends CitizenshipCountryDetailsState {
  const CitizenshipCountryDetailsInitial();
}

final class CitizenshipCountryDetailsLoading
    extends CitizenshipCountryDetailsState {
  const CitizenshipCountryDetailsLoading([super.data, this.preview]);
  final CitizenshipCountry? preview;
}

final class CitizenshipCountryDetailsSuccessful
    extends CitizenshipCountryDetailsState {
  const CitizenshipCountryDetailsSuccessful(
    CitizenshipCountryDetail super.data,
  );
}

final class CitizenshipCountryDetailsFailure
    extends CitizenshipCountryDetailsState {
  const CitizenshipCountryDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
