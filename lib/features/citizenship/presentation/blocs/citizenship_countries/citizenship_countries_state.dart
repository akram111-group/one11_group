part of 'citizenship_countries_bloc.dart';

sealed class CitizenshipCountriesState {
  const CitizenshipCountriesState([this.data]);

  final List<CitizenshipCountry>? data;
  Failure? get failure => null;
}

final class CitizenshipCountriesInitial extends CitizenshipCountriesState {
  const CitizenshipCountriesInitial();
}

final class CitizenshipCountriesLoading extends CitizenshipCountriesState {
  const CitizenshipCountriesLoading([super.data]);
}

final class CitizenshipCountriesSuccessful extends CitizenshipCountriesState {
  const CitizenshipCountriesSuccessful(List<CitizenshipCountry> super.data);
}

final class CitizenshipCountriesFailure extends CitizenshipCountriesState {
  const CitizenshipCountriesFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class CitizenshipCountriesEmpty extends CitizenshipCountriesSuccessful {
  const CitizenshipCountriesEmpty() : super(const []);
}
