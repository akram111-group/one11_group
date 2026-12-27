part of 'property_details_bloc.dart';

sealed class PropertyDetailsEvent {
  const PropertyDetailsEvent();
}

final class PropertyDetailsFetchRequested extends PropertyDetailsEvent {
  const PropertyDetailsFetchRequested({required this.propertyId});
  final String propertyId;
}
