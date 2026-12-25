class ProgrammeText {
  const ProgrammeText(this.english, this.arabic);
  final String english, arabic;
  String label(bool rtl) => rtl ? arabic : english;
}

enum ProgrammeSectionKind {
  overview,
  investment,
  eligibility,
  process,
  benefits,
}

enum CountryFactKind { capital, language, currency, area }

enum InvestmentKind { fund, realEstate, business }

enum CitizenshipTab { overview, steps, documents }

class ProgrammeSection {
  ProgrammeSection({
    required this.kind,
    required this.title,
    this.description,
    List<ProgrammeText> bullets = const [],
  }) : bullets = List.unmodifiable(bullets);
  final ProgrammeSectionKind kind;
  final ProgrammeText title;
  final ProgrammeText? description;
  final List<ProgrammeText> bullets;
}

class CitizenshipOverview {
  CitizenshipOverview({
    required this.title,
    required this.description,
    required this.image,
    required List<ProgrammeText> highlights,
    required List<ProgrammeSection> sections,
  }) : highlights = List.unmodifiable(highlights),
       sections = List.unmodifiable(sections);
  final ProgrammeText title, description;
  final Uri image;
  final List<ProgrammeText> highlights;
  final List<ProgrammeSection> sections;
}

class ProgrammeContent {
  const ProgrammeContent(this.intro, this.details, this.documents);
  final ProgrammeText intro, details, documents;
}

class CitizenshipCountry {
  const CitizenshipCountry({
    required this.id,
    required this.name,
    required this.flag,
    this.minimumInvestment,
    this.timeline,
    this.visaFreeCountries,
    this.content,
    required this.image,
  });
  final String id, flag;
  final ProgrammeText name;
  final ProgrammeText? timeline;
  final int? minimumInvestment, visaFreeCountries;
  final ProgrammeContent? content;
  bool get hasMetrics =>
      minimumInvestment != null &&
      visaFreeCountries != null &&
      timeline != null;
  final Uri image;
}

class CountryFact {
  const CountryFact(this.kind, this.title, this.value);
  final CountryFactKind kind;
  final ProgrammeText title, value;
}

class InvestmentOption {
  const InvestmentOption(this.kind, this.title, this.description);
  final InvestmentKind kind;
  final ProgrammeText title, description;
}

class ProgrammeStep {
  const ProgrammeStep(this.title, this.timing, this.description);
  final ProgrammeText title, timing, description;
}

class ProgrammeDocument {
  const ProgrammeDocument(this.title, this.description);
  final ProgrammeText title, description;
}

class CountryInformation {
  CountryInformation({
    required this.description,
    required List<CountryFact> facts,
    required List<InvestmentOption> investments,
    required List<ProgrammeText> eligibility,
    required List<ProgrammeStep> steps,
    required List<ProgrammeDocument> documents,
  }) : facts = List.unmodifiable(facts),
       investments = List.unmodifiable(investments),
       eligibility = List.unmodifiable(eligibility),
       steps = List.unmodifiable(steps),
       documents = List.unmodifiable(documents);
  final ProgrammeText description;
  final List<CountryFact> facts;
  final List<InvestmentOption> investments;
  final List<ProgrammeText> eligibility;
  final List<ProgrammeStep> steps;
  final List<ProgrammeDocument> documents;
}

class CitizenshipCountryDetail {
  const CitizenshipCountryDetail({required this.country, this.information});
  final CitizenshipCountry country;

  /// Only show country-specific content supplied by the design or backend.
  final CountryInformation? information;
}
