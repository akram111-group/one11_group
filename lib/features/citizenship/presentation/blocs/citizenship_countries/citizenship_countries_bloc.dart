import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/data/utils/api_fields.dart';
import '../../../../../core/data/utils/public_catalogue_cache.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/bloc_storage.dart';
import '../../../domain/entities/citizenship_programme.dart';
import '../../../domain/repositories/citizenship_repository.dart';

part 'citizenship_countries_event.dart';
part 'citizenship_countries_state.dart';

@injectable
class CitizenshipCountriesBloc
    extends HydratedBloc<CitizenshipCountriesEvent, CitizenshipCountriesState> {
  CitizenshipCountriesBloc({required this.citizenshipRepository})
    : _cache = PublicCatalogueCache(citizenshipRepository),
      super(const CitizenshipCountriesInitial(), storage: catalogueStorage()) {
    on<CitizenshipCountriesFetchRequested>(_onFetchRequested);
  }

  final PublicCatalogueCache<List<CitizenshipCountry>> _cache;
  @override
  String get storagePrefix => 'citizenship-countries.public.v1.';
  @override
  String get id => _cache.id;

  @override
  CitizenshipCountriesState? fromJson(Map<String, dynamic> json) {
    final countries = _cache.read(
      json,
      () => List<CitizenshipCountry>.unmodifiable([
        for (final item in rows(json['countries']))
          CitizenshipCountry(
            id: positiveId(item['id']).toString(),
            name: ProgrammeText(
              requiredText(item['name']),
              requiredText(item['ar_name']),
            ),
            image: _cache.readImage(item['image']) ?? Uri(),
            flag: item['flag'] as String,
          ),
      ]),
    );
    if (countries == null) return null;
    return countries.isEmpty
        ? const CitizenshipCountriesEmpty()
        : CitizenshipCountriesSuccessful(countries);
  }

  @override
  Map<String, dynamic>? toJson(CitizenshipCountriesState state) {
    if (state is! CitizenshipCountriesSuccessful) return null;
    final countries = state.data!;
    return _cache.write(
      countries,
      () => {
        'countries': [
          for (final c in countries)
            {
              'id': c.id,
              'name': c.name.english,
              'ar_name': c.name.arabic,
              'flag': c.flag,
              'image': _cache.image(c.image),
            },
        ],
      },
    );
  }

  final CitizenshipRepository citizenshipRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    CitizenshipCountriesFetchRequested event,
    Emitter<CitizenshipCountriesState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(CitizenshipCountriesLoading(state.data));
    final result = await citizenshipRepository.getCountries();
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(CitizenshipCountriesFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty
            ? const CitizenshipCountriesEmpty()
            : CitizenshipCountriesSuccessful(data),
      ),
    );
  }
}
