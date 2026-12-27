import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/service_detail.dart';
import '../../../domain/repositories/service_detail_repository.dart';

part 'country_dictionary_event.dart';
part 'country_dictionary_state.dart';

/// Only the public, bilingual dictionary is cached. Always revalidate on open.
@injectable
class CountryDictionaryBloc
    extends HydratedBloc<CountryDictionaryEvent, CountryDictionaryState> {
  CountryDictionaryBloc({
    required this.serviceDetailRepository,
    required this.configuration,
  }) : super(const CountryDictionaryInitial()) {
    on<CountryDictionaryRequested>(_onRequested);
  }

  final ServiceDetailRepository serviceDetailRepository;
  final Configuration configuration;
  bool _fetching = false;

  @override
  String get storagePrefix => 'country-dictionary.v1.';
  @override
  String get id => configuration.baseUrl;

  Future<void> _onRequested(
    CountryDictionaryRequested event,
    Emitter<CountryDictionaryState> emit,
  ) async {
    if (_fetching) return;
    _fetching = true;
    try {
      if (state.data == null) {
        emit(const CountryDictionaryLoading());
      }
      final result = await serviceDetailRepository.getDictionary();
      if (emit.isDone) return;
      result.fold(
        (failure) {
          if (state.data == null) {
            emit(CountryDictionaryFailure(failure));
          }
        },
        (countries) {
          emit(
            countries.isEmpty
                ? const CountryDictionaryEmpty()
                : CountryDictionarySuccessful(List.unmodifiable(countries)),
          );
        },
      );
    } finally {
      _fetching = false;
    }
  }

  @override
  Map<String, dynamic>? toJson(CountryDictionaryState state) =>
      state is CountryDictionarySuccessful ? state.toJson() : null;

  @override
  CountryDictionaryState? fromJson(Map<String, dynamic> json) =>
      CountryDictionarySuccessful.fromJson(json);
}
