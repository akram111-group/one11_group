import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/calculator_estimate.dart';
import '../../../domain/entities/calculator_household.dart';
import '../../../domain/repositories/calculator_repository.dart';

part 'calculator_estimate_event.dart';
part 'calculator_estimate_state.dart';

@injectable
class CalculatorEstimateBloc
    extends Bloc<CalculatorEstimateEvent, CalculatorEstimateState> {
  CalculatorEstimateBloc({required this.calculatorRepository})
    : super(const CalculatorEstimateInitial()) {
    on<CalculatorEstimateRequested>(_onRequested);
  }

  final CalculatorRepository calculatorRepository;

  Future<void> _onRequested(
    CalculatorEstimateRequested event,
    Emitter<CalculatorEstimateState> emit,
  ) async {
    final request = event.request;

    if (isClosed || state is CalculatorEstimateLoading) return;
    emit(CalculatorEstimateLoading(state.data));
    final result = await calculatorRepository.getEstimate(request);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(CalculatorEstimateFailure(failure, state.data)),
      (data) => emit(CalculatorEstimateSuccessful(data)),
    );
  }
}
