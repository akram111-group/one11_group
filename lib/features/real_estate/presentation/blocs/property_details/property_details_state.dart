part of 'property_details_bloc.dart';

sealed class PropertyDetailsState {
  const PropertyDetailsState([this.data]);

  final PropertyDetail? data;
  Failure? get failure => null;
}

final class PropertyDetailsInitial extends PropertyDetailsState {
  const PropertyDetailsInitial();
}

final class PropertyDetailsLoading extends PropertyDetailsState {
  const PropertyDetailsLoading([super.data, this.preview]);
  final Property? preview;
}

final class PropertyDetailsSuccessful extends PropertyDetailsState {
  const PropertyDetailsSuccessful(PropertyDetail super.data);
}

final class PropertyDetailsFailure extends PropertyDetailsState {
  const PropertyDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
