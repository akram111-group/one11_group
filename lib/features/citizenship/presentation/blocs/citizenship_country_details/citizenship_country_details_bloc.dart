import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/domain/utils/catalogue_preview.dart';
import '../../../domain/entities/citizenship_programme.dart';
import '../../../domain/repositories/citizenship_repository.dart';

part 'citizenship_country_details_event.dart';
part 'citizenship_country_details_state.dart';

@injectable
class CitizenshipCountryDetailsBloc
    extends
        Bloc<CitizenshipCountryDetailsEvent, CitizenshipCountryDetailsState> {
  CitizenshipCountryDetailsBloc({required this.citizenshipRepository})
    : super(const CitizenshipCountryDetailsInitial()) {
    on<CitizenshipCountryDetailsFetchRequested>(_onFetchRequested);
  }

  final CitizenshipRepository citizenshipRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    CitizenshipCountryDetailsFetchRequested event,
    Emitter<CitizenshipCountryDetailsState> emit,
  ) async {
    final revision = ++_requestRevision;
    final previous = state.data?.country.id == event.countryId
        ? state.data
        : null;
    final source = citizenshipRepository;
    final preview = source is CataloguePreview<CitizenshipCountry>
        ? (source as CataloguePreview<CitizenshipCountry>).previewFor(
            event.countryId,
          )
        : null;
    emit(CitizenshipCountryDetailsLoading(previous, preview));
    final result = await citizenshipRepository.getCountry(event.countryId);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(CitizenshipCountryDetailsFailure(failure, state.data)),
      (data) => emit(CitizenshipCountryDetailsSuccessful(data)),
    );
  }
}
