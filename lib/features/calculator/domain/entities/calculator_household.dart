import 'calculator_applicant.dart';

enum CalculatorFamilyMember { spouse, childUnder18, childAdult, parent }

class CalculatorHouseholdDraft {
  CalculatorHouseholdDraft(
    Map<CalculatorFamilyMember, int> counts, {
    Map<(CalculatorFamilyMember, int), RelativeDetails> details = const {},
  }) : counts = Map.unmodifiable(counts),
       details = Map.unmodifiable(details);
  final Map<(CalculatorFamilyMember, int), RelativeDetails> details;
  Iterable<RelativeDetails> get members sync* {
    for (final group in CalculatorFamilyMember.values) {
      for (var index = 0; index < count(group); index++) {
        yield details[(group, index)] ?? RelativeDetails(group);
      }
    }
  }

  final Map<CalculatorFamilyMember, int> counts;
  int count(CalculatorFamilyMember member) => counts[member] ?? 0;
  int get total => 1 + counts.values.fold(0, (sum, count) => sum + count);
}

class RelativeDetails {
  const RelativeDetails(
    this.group, {
    this.age,
    this.childRelation,
    this.sameNationality = true,
    this.nationality,
  });
  final CalculatorFamilyMember group;
  final int? age;
  final String? childRelation;
  final bool sameNationality;
  final CalculatorNationality? nationality;
  String? get relationship => switch (group) {
    CalculatorFamilyMember.spouse => 'spouse',
    CalculatorFamilyMember.parent => 'parent',
    _ => childRelation,
  };
  bool get validAge {
    final years = age;
    if (years == null || years < 0 || years > 120) return false;
    return switch (group) {
      CalculatorFamilyMember.childUnder18 => years < 18,
      CalculatorFamilyMember.childAdult => years >= 18 && years <= 30,
      _ => true,
    };
  }

  bool get valid =>
      validAge &&
      (sameNationality || nationality != null) &&
      relationship != null &&
      (group == CalculatorFamilyMember.spouse ||
          group == CalculatorFamilyMember.parent ||
          const ['son', 'daughter'].contains(childRelation));
}

class CalculatorHouseholdOptions {
  CalculatorHouseholdOptions({
    required Map<CalculatorFamilyMember, int> maximumCounts,
    required this.initialDraft,
    this.requiresDetails = false,
  }) : assert(
         CalculatorFamilyMember.values.every(
           (m) => (maximumCounts[m] ?? 0) >= 0,
         ),
       ),
       maximumCounts = Map.unmodifiable(maximumCounts);

  /// UI bounds supplied by the repository, not eligibility decisions.
  final Map<CalculatorFamilyMember, int> maximumCounts;
  final CalculatorHouseholdDraft initialDraft;
  final bool requiresDetails;
}

class CalculatorEstimateRequest {
  const CalculatorEstimateRequest({
    required this.applicant,
    required this.household,
  });
  final CalculatorApplicantDetails applicant;
  final CalculatorHouseholdDraft household;

  /// Each calculation must carry one scalar programme ID, even for Select all.
  List<CalculatorEstimateRequest> get individualRequests {
    if (applicant.additionalProgrammes.isEmpty) return [this];
    return [
      for (final programme in [
        applicant.programme,
        ...applicant.additionalProgrammes,
      ])
        CalculatorEstimateRequest(
          applicant: CalculatorApplicantDetails(
            programme: programme,
            nationality: applicant.nationality,
            age: applicant.age,
          ),
          household: household,
        ),
    ];
  }
}
