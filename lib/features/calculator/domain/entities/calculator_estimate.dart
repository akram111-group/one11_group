sealed class CalculatorEstimateOutcome {
  const CalculatorEstimateOutcome();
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
