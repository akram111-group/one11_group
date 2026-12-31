part of 'calculator_selection_bloc.dart';

sealed class CalculatorSelectionEvent {}

final class CalculatorSelectionRequested extends CalculatorSelectionEvent {}

final class CalculatorProgrammeSelected extends CalculatorSelectionEvent {
  CalculatorProgrammeSelected(this.id);
  final String id;
}

final class CalculatorAllProgrammesToggled extends CalculatorSelectionEvent {}
