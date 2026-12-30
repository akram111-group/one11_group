part of 'calculator_estimate_bloc.dart';

sealed class CalculatorEstimateState {
  const CalculatorEstimateState([this.data]);

  final CalculatorEstimateOutcome? data;
  Failure? get failure => null;
}

final class CalculatorEstimateInitial extends CalculatorEstimateState {
  const CalculatorEstimateInitial();
}

final class CalculatorEstimateLoading extends CalculatorEstimateState {
  const CalculatorEstimateLoading([super.data]);
}

final class CalculatorEstimateSuccessful extends CalculatorEstimateState {
  const CalculatorEstimateSuccessful(
    CalculatorEstimateOutcome super.data, {
    this.optionIndex = 0,
  });
  final int optionIndex;
}

final class CalculatorEstimateFailure extends CalculatorEstimateState {
  const CalculatorEstimateFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
