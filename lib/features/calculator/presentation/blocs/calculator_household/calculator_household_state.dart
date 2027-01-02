part of 'calculator_household_bloc.dart';

class CalculatorHouseholdSelection {
  const CalculatorHouseholdSelection(this.options, this.draft);
  final CalculatorHouseholdOptions options;
  final CalculatorHouseholdDraft draft;
}

sealed class CalculatorHouseholdState {
  const CalculatorHouseholdState([this.data]);

  final CalculatorHouseholdSelection? data;
  Failure? get failure => null;
}

final class CalculatorHouseholdInitial extends CalculatorHouseholdState {
  const CalculatorHouseholdInitial();
}

final class CalculatorHouseholdLoading extends CalculatorHouseholdState {
  const CalculatorHouseholdLoading([super.data]);
}

final class CalculatorHouseholdSuccessful extends CalculatorHouseholdState {
  const CalculatorHouseholdSuccessful(CalculatorHouseholdSelection super.data);
}

final class CalculatorHouseholdFailure extends CalculatorHouseholdState {
  const CalculatorHouseholdFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
