import '../../../domain/entities/calculator_estimate.dart';
import '../../../domain/entities/calculator_household.dart';

/// Exact Figma snapshot only. No live quote, formula or inferred pricing.
abstract final class CalculatorEstimateDesignContent {
  static CalculatorEstimateOutcome read(CalculatorEstimateRequest request) {
    final applicant = request.applicant;
    final family = request.household;
    if (applicant.programme.id != 'st-kitts-nevis' ||
        applicant.programme.currency != 'USD' ||
        applicant.programme.minimumInvestment != 250000 ||
        applicant.nationality.id != 'AE' ||
        applicant.age != 38 ||
        family.count(CalculatorFamilyMember.spouse) != 1 ||
        family.count(CalculatorFamilyMember.childUnder18) != 2 ||
        family.count(CalculatorFamilyMember.childAdult) != 0 ||
        family.count(CalculatorFamilyMember.parent) != 0) {
      return const CalculatorEstimateUnavailable();
    }
    return const CalculatorCostEstimate(
      currency: 'USD',
      totalMinor: 37250000,
      investmentMinor: 25000000,
      familyMinor: 7500000,
      feesMinor: 4750000,
      minimumMonths: 4,
      maximumMonths: 6,
      isReference: true,
    );
  }
}
