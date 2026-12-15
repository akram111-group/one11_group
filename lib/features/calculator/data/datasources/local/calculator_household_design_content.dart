import '../../../domain/entities/calculator_household.dart';

/// Reference selections from Figma. Replace with programme API configuration.
abstract final class CalculatorHouseholdDesignContent {
  static CalculatorHouseholdOptions read() => CalculatorHouseholdOptions(
    maximumCounts: const {
      CalculatorFamilyMember.spouse: 1,
      CalculatorFamilyMember.childUnder18: 10,
      CalculatorFamilyMember.childAdult: 10,
      CalculatorFamilyMember.parent: 4,
    },
    initialDraft: CalculatorHouseholdDraft(const {
      CalculatorFamilyMember.spouse: 1,
      CalculatorFamilyMember.childUnder18: 2,
      CalculatorFamilyMember.childAdult: 0,
      CalculatorFamilyMember.parent: 0,
    }),
  );
}
