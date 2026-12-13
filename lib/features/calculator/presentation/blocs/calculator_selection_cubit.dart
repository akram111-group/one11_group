import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/calculator_programme.dart';
import '../../domain/repositories/calculator_repository.dart';

class CalculatorSelectionData {
  const CalculatorSelectionData({required this.catalogue, this.selectedId});
  final CalculatorCatalogue catalogue;
  final String? selectedId;
  CalculatorProgramme? get selected =>
      catalogue.programmes.where((p) => p.id == selectedId).firstOrNull;
}

@injectable
class CalculatorSelectionCubit extends RequestCubit<CalculatorSelectionData> {
  CalculatorSelectionCubit(this._repository);
  final CalculatorRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final previousId = state.data?.selectedId;
    await run(
      () async => (await _repository.getCatalogue()).map((catalogue) {
        final preferred = previousId ?? catalogue.initialProgrammeId;
        return CalculatorSelectionData(
          catalogue: catalogue,
          selectedId: catalogue.programmes.any((p) => p.id == preferred)
              ? preferred
              : null,
        );
      }),
    );
  }

  void select(String id) {
    final data = state.data;
    if (isClosed ||
        data == null ||
        state.status == RequestStatus.loading ||
        !data.catalogue.programmes.any((p) => p.id == id) ||
        data.selectedId == id) {
      return;
    }
    emit(
      RequestState(
        status: RequestStatus.success,
        data: CalculatorSelectionData(
          catalogue: data.catalogue,
          selectedId: id,
        ),
      ),
    );
  }
}
