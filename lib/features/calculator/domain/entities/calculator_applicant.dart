import 'calculator_programme.dart';

class CalculatorNationality {
  const CalculatorNationality(
    this.id,
    this.name,
    this.arabicName, {
    this.searchAlias,
  });
  final String? searchAlias;
  final String id, name, arabicName;
  String label(bool arabic) => arabic ? arabicName : name;
}

class CalculatorApplicantOptions {
  CalculatorApplicantOptions({
    required List<CalculatorNationality> nationalities,
    this.initialNationalityId,
    this.initialAge = 38,
    this.minimumAge = 0,
    this.maximumAge = 120,
  }) : assert(minimumAge >= 0 && maximumAge >= minimumAge),
       nationalities = List.unmodifiable(nationalities);
  final List<CalculatorNationality> nationalities;
  final String? initialNationalityId;

  /// Input limits only; these do not establish programme eligibility.
  final int initialAge, minimumAge, maximumAge;
}

class CalculatorApplicantDraft {
  const CalculatorApplicantDraft({
    required this.nationalityId,
    required this.age,
  });
  final String? nationalityId;
  final int age;
}

class CalculatorApplicantDetails {
  const CalculatorApplicantDetails({
    required this.programme,
    this.additionalProgrammes = const [],
    required this.nationality,
    required this.age,
  });
  final CalculatorProgramme programme;
  final List<CalculatorProgramme> additionalProgrammes;
  final CalculatorNationality nationality;
  final int age;
}
