part of 'calculator_estimate_bloc.dart';

sealed class CalculatorEstimateEvent {}

final class CalculatorEstimateRequested extends CalculatorEstimateEvent {
  CalculatorEstimateRequested(this.request);
  final CalculatorEstimateRequest request;
}
