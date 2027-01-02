import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/property.dart';
import '../../../domain/repositories/real_estate_repository.dart';

part 'property_listing_event.dart';
part 'property_listing_state.dart';

@injectable
class PropertyListingBloc
    extends Bloc<PropertyListingEvent, PropertyListingState> {
  PropertyListingBloc({required this.realEstateRepository})
    : super(const PropertyListingInitial()) {
    on<PropertyListingFetchRequested>(_onFetchRequested);
  }

  final RealEstateRepository realEstateRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    PropertyListingFetchRequested event,
    Emitter<PropertyListingState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(PropertyListingLoading(state.data));
    final result = await realEstateRepository.getProperties(event.countryId);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(PropertyListingFailure(failure, state.data)),
      (data) => emit(PropertyListingSuccessful(data)),
    );
  }
}
