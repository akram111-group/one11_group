part of 'calculator_applicant_bloc.dart';

sealed class CalculatorApplicantEvent {}

final class CalculatorApplicantRequested extends CalculatorApplicantEvent {
  CalculatorApplicantRequested(this.programmeId, {this.draft});
  final String programmeId;
  final CalculatorApplicantDraft? draft;
}

final class CalculatorApplicantNationalitySelected
    extends CalculatorApplicantEvent {
  CalculatorApplicantNationalitySelected(this.id);
  final String id;
}

final class CalculatorApplicantAgeChanged extends CalculatorApplicantEvent {
  CalculatorApplicantAgeChanged(this.delta);
  final int delta;
}
