enum CalculatorProgrammeCategory { citizenship, goldenVisa }

/// Public catalogue data; a displayed minimum is not a calculated quote.
class CalculatorProgramme {
  const CalculatorProgramme({
    required this.id,
    required this.name,
    this.category,
    this.minimumInvestment,
    required this.currency,
    required this.image,
    this.arabicName,
  }) : assert(minimumInvestment == null || minimumInvestment >= 0);
  final String id, name, currency;
  final String? arabicName;
  final CalculatorProgrammeCategory? category;
  final int? minimumInvestment;
  final Uri image;
  String label(bool arabic) => arabic ? arabicName ?? name : name;
}

class CalculatorCatalogue {
  CalculatorCatalogue({
    required List<CalculatorProgramme> programmes,
    this.initialProgrammeId,
  }) : programmes = List.unmodifiable(programmes);
  final List<CalculatorProgramme> programmes;
  final String? initialProgrammeId;
}
