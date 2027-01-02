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
    on<CalculatorEstimateRetryRequested>(_onRetry);
    on<CalculatorOptionSelected>(_onOptionSelected);
  }

  final CalculatorRepository calculatorRepository;

  void _onOptionSelected(
    CalculatorOptionSelected event,
    Emitter<CalculatorEstimateState> emit,
  ) {
    final current = state;
    final entry = current is CalculatorComparison
        ? current.entries[event.programmeId]
        : current;
    final quote = entry?.data;
    if (entry is! CalculatorEstimateSuccessful ||
        quote is! ProgrammeQuote ||
        event.index < 0 ||
        event.index >= quote.costs.length) {
      return;
    }
    final option = CalculatorEstimateSuccessful(
      quote,
      optionIndex: event.index,
    );
    emit(
      current is CalculatorComparison
          ? current.update(event.programmeId!, option)
          : option,
    );
  }

  Future<void> _onRequested(
    CalculatorEstimateRequested event,
    Emitter<CalculatorEstimateState> emit,
  ) async {
    if (isClosed ||
        state is CalculatorEstimateLoading ||
        state is CalculatorComparison) {
      return;
    }
    final requests = event.request.individualRequests;
    if (requests.length == 1) {
      emit(CalculatorEstimateLoading(state.data));
      final result = await _estimate(requests.single, previous: state.data);
      if (!isClosed && !emit.isDone) emit(result);
      return;
    }
    emit(
      CalculatorComparison({
        for (final request in requests)
          request.applicant.programme.id: const CalculatorEstimateLoading(),
      }),
    );
    // Bound the number of simultaneous requests when the user selects all.
    final pending = requests.iterator;
    Future<void> worker() async {
      while (!isClosed && !emit.isDone && pending.moveNext()) {
        await _loadEntry(pending.current, emit);
      }
    }

    await Future.wait([for (var i = 0; i < 3; i++) worker()]);
  }

  Future<CalculatorEstimateState> _estimate(
    CalculatorEstimateRequest request, {
    CalculatorEstimateOutcome? previous,
  }) async {
    final result = await calculatorRepository.getEstimate(request);
    return result.fold(
      (failure) => CalculatorEstimateFailure(failure, previous),
      (data) => CalculatorEstimateSuccessful(data),
    );
  }

  Future<void> _loadEntry(
    CalculatorEstimateRequest request,
    Emitter<CalculatorEstimateState> emit,
  ) async {
    final result = await _estimate(request);
    final current = state;
    if (isClosed || emit.isDone || current is! CalculatorComparison) return;
    emit(current.update(request.applicant.programme.id, result));
  }

  Future<void> _onRetry(
    CalculatorEstimateRetryRequested event,
    Emitter<CalculatorEstimateState> emit,
  ) async {
    final current = state;
    final id = event.request.applicant.programme.id;
    if (current is! CalculatorComparison ||
        current.entries[id] is! CalculatorEstimateFailure) {
      return;
    }
    emit(current.update(id, const CalculatorEstimateLoading()));
    await _loadEntry(event.request, emit);
  }
}
