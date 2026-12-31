import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/calculator_household.dart';
import '../../../domain/repositories/calculator_repository.dart';

part 'calculator_pdf_event.dart';
part 'calculator_pdf_state.dart';

@injectable
class CalculatorPdfBloc extends Bloc<CalculatorPdfEvent, CalculatorPdfState> {
  CalculatorPdfBloc({required this.calculatorRepository})
    : super(const CalculatorPdfInitial()) {
    on<CalculatorPdfRequested>(_onRequested);
    on<CalculatorPdfDismissed>(
      (event, emit) => emit(const CalculatorPdfInitial()),
    );
  }

  final CalculatorRepository calculatorRepository;

  Future<void> _onRequested(
    CalculatorPdfRequested event,
    Emitter<CalculatorPdfState> emit,
  ) async {
    if (state is CalculatorPdfLoading || state is CalculatorPdfReady) return;
    emit(const CalculatorPdfLoading());
    final result = await calculatorRepository.exportPdf(
      event.request,
      selectedTypes: event.selectedTypes,
      language: event.language,
    );
    if (emit.isDone || isClosed) return;
    result.fold(
      (_) => emit(const CalculatorPdfFailure()),
      (bytes) => emit(CalculatorPdfReady(bytes)),
    );
  }
}
