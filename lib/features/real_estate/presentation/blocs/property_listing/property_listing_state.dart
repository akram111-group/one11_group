part of 'property_listing_bloc.dart';

sealed class PropertyListingState {
  const PropertyListingState([this.data]);

  final PropertyCatalogue? data;
  Failure? get failure => null;
}

final class PropertyListingInitial extends PropertyListingState {
  const PropertyListingInitial();
}

final class PropertyListingLoading extends PropertyListingState {
  const PropertyListingLoading([super.data]);
}

final class PropertyListingSuccessful extends PropertyListingState {
  const PropertyListingSuccessful(PropertyCatalogue super.data);
}

final class PropertyListingFailure extends PropertyListingState {
  const PropertyListingFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
