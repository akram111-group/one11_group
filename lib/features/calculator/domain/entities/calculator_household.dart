import 'calculator_applicant.dart';

enum CalculatorFamilyMember { spouse, childUnder18, childAdult, parent }

class CalculatorHouseholdDraft {
  CalculatorHouseholdDraft(Map<CalculatorFamilyMember, int> counts)
    : counts = Map.unmodifiable(counts);
  final Map<CalculatorFamilyMember, int> counts;
  int count(CalculatorFamilyMember member) => counts[member] ?? 0;
  int get total => 1 + counts.values.fold(0, (sum, count) => sum + count);
}

class CalculatorHouseholdOptions {
  CalculatorHouseholdOptions({
    required Map<CalculatorFamilyMember, int> maximumCounts,
    required this.initialDraft,
  }) : assert(
         CalculatorFamilyMember.values.every(
           (m) => (maximumCounts[m] ?? 0) >= 0,
         ),
       ),
       maximumCounts = Map.unmodifiable(maximumCounts);

  /// UI bounds supplied by the repository, not eligibility decisions.
  final Map<CalculatorFamilyMember, int> maximumCounts;
  final CalculatorHouseholdDraft initialDraft;
}

class CalculatorEstimateRequest {
  const CalculatorEstimateRequest({
    required this.applicant,
    required this.household,
  });
  final CalculatorApplicantDetails applicant;
  final CalculatorHouseholdDraft household;
}
