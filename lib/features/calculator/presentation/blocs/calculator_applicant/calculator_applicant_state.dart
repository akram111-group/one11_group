part of 'calculator_applicant_bloc.dart';

class CalculatorApplicantSelection {
  const CalculatorApplicantSelection(this.options, this.draft);
  final CalculatorApplicantOptions options;
  final CalculatorApplicantDraft draft;
  CalculatorNationality? get nationality => options.nationalities
      .where((n) => n.id == draft.nationalityId)
      .firstOrNull;
}

sealed class CalculatorApplicantState {
  const CalculatorApplicantState([this.data]);

  final CalculatorApplicantSelection? data;
  Failure? get failure => null;
}

final class CalculatorApplicantInitial extends CalculatorApplicantState {
  const CalculatorApplicantInitial();
}

final class CalculatorApplicantLoading extends CalculatorApplicantState {
  const CalculatorApplicantLoading([super.data]);
}

final class CalculatorApplicantSuccessful extends CalculatorApplicantState {
  const CalculatorApplicantSuccessful(CalculatorApplicantSelection super.data);
}

final class CalculatorApplicantFailure extends CalculatorApplicantState {
  const CalculatorApplicantFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
