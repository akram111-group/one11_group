part of 'calculator_selection_bloc.dart';

class CalculatorSelectionData {
  const CalculatorSelectionData({required this.catalogue, this.selectedId});
  final CalculatorCatalogue catalogue;
  final String? selectedId;
  CalculatorProgramme? get selected =>
      catalogue.programmes.where((p) => p.id == selectedId).firstOrNull;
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
