import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/domain/utils/catalogue_preview.dart';
import '../../../domain/entities/property.dart';
import '../../../domain/repositories/real_estate_repository.dart';

part 'property_details_event.dart';
part 'property_details_state.dart';

@injectable
class PropertyDetailsBloc
    extends Bloc<PropertyDetailsEvent, PropertyDetailsState> {
  PropertyDetailsBloc({required this.realEstateRepository})
    : super(const PropertyDetailsInitial()) {
    on<PropertyDetailsFetchRequested>(_onFetchRequested);
  }

  final RealEstateRepository realEstateRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    PropertyDetailsFetchRequested event,
    Emitter<PropertyDetailsState> emit,
  ) async {
    final revision = ++_requestRevision;
    final previous = state.data?.property.id == event.propertyId
        ? state.data
        : null;
    final source = realEstateRepository;
    final preview = source is CataloguePreview<Property>
        ? (source as CataloguePreview<Property>).previewFor(event.propertyId)
        : null;
    emit(PropertyDetailsLoading(previous, preview));
    final result = await realEstateRepository.getProperty(event.propertyId);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(PropertyDetailsFailure(failure, state.data)),
      (data) => emit(PropertyDetailsSuccessful(data)),
    );
  }
}
