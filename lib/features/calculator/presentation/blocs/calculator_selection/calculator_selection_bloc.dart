import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/data/utils/api_fields.dart';
import '../../../../../core/data/utils/public_catalogue_cache.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/bloc_storage.dart';
import '../../../domain/entities/calculator_programme.dart';
import '../../../domain/repositories/calculator_repository.dart';

part 'calculator_selection_event.dart';
part 'calculator_selection_state.dart';

@injectable
class CalculatorSelectionBloc
    extends HydratedBloc<CalculatorSelectionEvent, CalculatorSelectionState> {
  CalculatorSelectionBloc({required this.calculatorRepository})
    : _cache = PublicCatalogueCache(calculatorRepository),
      super(const CalculatorSelectionInitial(), storage: catalogueStorage()) {
    on<CalculatorSelectionRequested>(_onRequested);
    on<CalculatorProgrammeSelected>(_onProgrammeToggled);
    on<CalculatorAllProgrammesToggled>(_onAllToggled);
  }

  final PublicCatalogueCache<CalculatorCatalogue> _cache;
  @override
  String get storagePrefix => 'calculator-selection.public.v1.';
  @override
  String get id => _cache.id;

  @override
  CalculatorSelectionState? fromJson(Map<String, dynamic> json) {
    final catalogue = _cache.read(
      json,
      () => CalculatorCatalogue(
        programmes: [
          for (final item in rows(json['programmes']))
            CalculatorProgramme(
              id: positiveId(item['id']).toString(),
              name: requiredText(item['name']),
              arabicName: item['ar_name'] as String?,
              currency: requiredText(item['currency']),
              image: _cache.readImage(item['image']) ?? Uri(),
            ),
        ],
      ),
    );
    return catalogue == null
        ? null
        : CalculatorSelectionSuccessful(CalculatorSelectionData(catalogue));
  }

  @override
  Map<String, dynamic>? toJson(CalculatorSelectionState state) {
    if (state is! CalculatorSelectionSuccessful) return null;
    final catalogue = state.data!.catalogue;
    return _cache.write(
      catalogue,
      () => {
        'programmes': [
          for (final p in catalogue.programmes)
            {
              'id': p.id,
              'name': p.name,
              'ar_name': p.arabicName,
              'currency': p.currency,
              'image': _cache.image(p.image),
            },
        ],
      },
    );
  }

  final CalculatorRepository calculatorRepository;

  Future<void> _onRequested(
    CalculatorSelectionRequested event,
    Emitter<CalculatorSelectionState> emit,
  ) async {
    if (isClosed || state is CalculatorSelectionLoading) return;
    final previous = state.data;
    emit(CalculatorSelectionLoading(previous));
    final result = (await calculatorRepository.getCatalogue()).map(
      (catalogue) => CalculatorSelectionData(
        catalogue,
        selection: previous == null || previous.catalogue.programmes.isEmpty
            ? null
            : previous.selectedIds,
      ),
    );
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(CalculatorSelectionFailure(failure, state.data)),
      (data) => emit(CalculatorSelectionSuccessful(data)),
    );
  }

  void _onProgrammeToggled(
    CalculatorProgrammeSelected event,
    Emitter<CalculatorSelectionState> emit,
  ) {
    final data = state.data;
    if (data == null ||
        state is CalculatorSelectionLoading ||
        !data.catalogue.programmes.any((p) => p.id == event.id)) {
      return;
    }
    final ids = {...data.selectedIds};
    if (!ids.remove(event.id)) ids.add(event.id);
    emit(
      CalculatorSelectionSuccessful(
        CalculatorSelectionData(data.catalogue, selection: ids),
      ),
    );
  }

  void _onAllToggled(
    CalculatorAllProgrammesToggled event,
    Emitter<CalculatorSelectionState> emit,
  ) {
    final data = state.data;
    if (data == null || state is CalculatorSelectionLoading) return;
    final all = data.catalogue.programmes.map((p) => p.id).toSet();
    emit(
      CalculatorSelectionSuccessful(
        CalculatorSelectionData(
          data.catalogue,
          selection: data.selectedIds.containsAll(all) ? <String>{} : all,
        ),
      ),
    );
  }
}
