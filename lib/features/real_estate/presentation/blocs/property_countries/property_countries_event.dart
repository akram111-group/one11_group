part of 'property_countries_bloc.dart';

sealed class PropertyCountriesEvent {
  const PropertyCountriesEvent();
}

final class PropertyCountriesFetchRequested extends PropertyCountriesEvent {
  const PropertyCountriesFetchRequested();
}
