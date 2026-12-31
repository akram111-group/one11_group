part of 'calculator_pdf_bloc.dart';

sealed class CalculatorPdfState {
  const CalculatorPdfState();
}

final class CalculatorPdfInitial extends CalculatorPdfState {
  const CalculatorPdfInitial();
}

final class CalculatorPdfLoading extends CalculatorPdfState {
  const CalculatorPdfLoading();
}

final class CalculatorPdfReady extends CalculatorPdfState {
  const CalculatorPdfReady(this.bytes);
  final Uint8List bytes;
}

final class CalculatorPdfFailure extends CalculatorPdfState {
  const CalculatorPdfFailure();
}
