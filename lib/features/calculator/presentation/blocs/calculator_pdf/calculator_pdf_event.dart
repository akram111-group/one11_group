part of 'calculator_pdf_bloc.dart';

sealed class CalculatorPdfEvent {}

final class CalculatorPdfRequested extends CalculatorPdfEvent {
  CalculatorPdfRequested(this.request, this.selectedTypes, this.language);

  final CalculatorEstimateRequest request;
  final Map<String, int> selectedTypes;
  final String language;
}

final class CalculatorPdfDismissed extends CalculatorPdfEvent {}
