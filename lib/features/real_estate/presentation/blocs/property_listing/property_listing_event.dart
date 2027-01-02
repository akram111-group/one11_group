part of 'property_listing_bloc.dart';

sealed class PropertyListingEvent {
  const PropertyListingEvent();
}

final class PropertyListingFetchRequested extends PropertyListingEvent {
  const PropertyListingFetchRequested({required this.countryId});
  final String countryId;
}
