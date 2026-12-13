import '../../../domain/entities/calculator_household.dart';

/// Reference selections from Figma. Replace with programme API configuration.
abstract final class CalculatorHouseholdDesignContent {
  static CalculatorHouseholdOptions read() => CalculatorHouseholdOptions(
    maximumCounts: const {
      CalculatorFamilyMember.spouse: 1,
      CalculatorFamilyMember.childUnder18: 20,
      CalculatorFamilyMember.childAdult: 20,
      CalculatorFamilyMember.parent: 2,
    },
    initialDraft: CalculatorHouseholdDraft(const {
      CalculatorFamilyMember.spouse: 1,
      CalculatorFamilyMember.childUnder18: 2,
      CalculatorFamilyMember.childAdult: 0,
      CalculatorFamilyMember.parent: 0,
    }),
  );
}
