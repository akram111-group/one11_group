part of 'calculator_estimate_bloc.dart';

sealed class CalculatorEstimateEvent {}

final class CalculatorEstimateRequested extends CalculatorEstimateEvent {
  CalculatorEstimateRequested(this.request);
  final CalculatorEstimateRequest request;
}

final class CalculatorOptionSelected extends CalculatorEstimateEvent {
  CalculatorOptionSelected(this.index);
  final int index;
}
