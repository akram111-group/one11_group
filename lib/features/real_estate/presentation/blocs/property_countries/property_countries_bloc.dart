import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/property.dart';
import '../../../domain/repositories/real_estate_repository.dart';

part 'property_countries_event.dart';
part 'property_countries_state.dart';

@injectable
class PropertyCountriesBloc
    extends HydratedBloc<PropertyCountriesEvent, PropertyCountriesState> {
  PropertyCountriesBloc({
    required this.realEstateRepository,
    required this.configuration,
  }) : super(const PropertyCountriesInitial()) {
    on<PropertyCountriesFetchRequested>(_onFetchRequested);
  }

  final RealEstateRepository realEstateRepository;

  final Configuration configuration;

  @override
  String get storagePrefix => 'property-countries.v2.';
  @override
  String get id => configuration.baseUrl;

  @override
  PropertyCountriesState? fromJson(Map<String, dynamic> json) =>
      PropertyCountriesSuccessful.fromJson(json, id);

  @override
  Map<String, dynamic>? toJson(PropertyCountriesState state) =>
      state is PropertyCountriesSuccessful ? state.toJson(id) : null;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    PropertyCountriesFetchRequested event,
    Emitter<PropertyCountriesState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(PropertyCountriesLoading(state.data));
    final result = await realEstateRepository.getCountries();
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(PropertyCountriesFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty
            ? const PropertyCountriesEmpty()
            : PropertyCountriesSuccessful(data),
      ),
    );
  }
}
