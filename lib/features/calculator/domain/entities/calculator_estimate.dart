sealed class CalculatorEstimateOutcome {
  const CalculatorEstimateOutcome();
}

class ProgrammeQuote extends CalculatorEstimateOutcome {
  ProgrammeQuote(List<ProgrammeCost> values)
    : costs = List.unmodifiable(values);
  final List<ProgrammeCost> costs;
}

class ProgrammeCost {
  const ProgrammeCost(
    this.name,
    this.arabicName,
    this.cost,
    this.lines,
    this.arabicLines, {
    this.typeId,
  });
  final int? typeId;
  final String name, arabicName, cost;
  final List<String> lines, arabicLines;
}

class ProgrammeIneligible extends CalculatorEstimateOutcome {
  const ProgrammeIneligible(this.message, this.arabicMessage);
  final String message, arabicMessage;
}

class CalculatorEstimateUnavailable extends CalculatorEstimateOutcome {
  const CalculatorEstimateUnavailable();
}

/// All amounts are integer minor currency units, supplied by the repository.
/// The UI does not calculate or infer programme fees.
class CalculatorCostEstimate extends CalculatorEstimateOutcome {
  const CalculatorCostEstimate({
    required this.currency,
    required this.totalMinor,
    required this.investmentMinor,
    required this.familyMinor,
    required this.feesMinor,
    required this.minimumMonths,
    required this.maximumMonths,
    this.isReference = false,
  });
  final String currency;
  final int totalMinor, investmentMinor, familyMinor, feesMinor;
  final int minimumMonths, maximumMonths;
  final bool isReference;
}
