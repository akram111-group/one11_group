part of 'calculator_selection_bloc.dart';

class CalculatorSelectionData {
  factory CalculatorSelectionData(
    CalculatorCatalogue catalogue, {
    Set<String>? selection,
  }) {
    final ids = selection ?? <String?>{catalogue.defaultId};
    return CalculatorSelectionData._(
      catalogue,
      Set.unmodifiable(
        catalogue.programmes.map((p) => p.id).where(ids.contains),
      ),
    );
  }

  const CalculatorSelectionData._(this.catalogue, this.selectedIds);

  final CalculatorCatalogue catalogue;
  final Set<String> selectedIds;
  List<CalculatorProgramme> get selected => List.unmodifiable(
    catalogue.programmes.where((p) => selectedIds.contains(p.id)),
  );
}

sealed class CalculatorSelectionState {
  const CalculatorSelectionState([this.data]);

  final CalculatorSelectionData? data;
  Failure? get failure => null;
}

final class CalculatorSelectionInitial extends CalculatorSelectionState {
  const CalculatorSelectionInitial();
}

final class CalculatorSelectionLoading extends CalculatorSelectionState {
  const CalculatorSelectionLoading([super.data]);
}

final class CalculatorSelectionSuccessful extends CalculatorSelectionState {
  const CalculatorSelectionSuccessful(CalculatorSelectionData super.data);
}

final class CalculatorSelectionFailure extends CalculatorSelectionState {
  const CalculatorSelectionFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
