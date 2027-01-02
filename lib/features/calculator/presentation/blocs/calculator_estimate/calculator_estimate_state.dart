part of 'calculator_estimate_bloc.dart';

sealed class CalculatorEstimateState {
  const CalculatorEstimateState([this.data]);

  final CalculatorEstimateOutcome? data;
  Failure? get failure => null;

  /// Wait for all requests to settle. Only quoted options have exportable IDs.
  Map<String, int> selectedPdfTypes(String firstProgrammeId) {
    final results = switch (this) {
      CalculatorComparison(:final entries) => entries,
      _ => {firstProgrammeId: this},
    };
    final types = <String, int>{};
    for (final entry in results.entries) {
      final result = entry.value;
      if (result is CalculatorEstimateLoading) return const {};
      final quote = result.data;
      if (result is CalculatorEstimateSuccessful && quote is ProgrammeQuote) {
        final id = quote.costs[result.optionIndex].typeId;
        if (id != null) types[entry.key] = id;
      }
    }
    return Map.unmodifiable(types);
  }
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

/// Each entry has an independent loading, error, eligibility and option state.
final class CalculatorComparison extends CalculatorEstimateState {
  CalculatorComparison(Map<String, CalculatorEstimateState> entries)
    : entries = Map.unmodifiable(entries);

  final Map<String, CalculatorEstimateState> entries;
  CalculatorComparison update(String id, CalculatorEstimateState next) =>
      CalculatorComparison({...entries, id: next});
}
