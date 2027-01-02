/// Only services with an implemented application form can start intake.
enum PublicService {
  attestation('document-attestation'),
  visaApplication('visa-application');

  const PublicService(this.slug);
  final String slug;
  static PublicService? fromSlug(String slug) =>
      values.where((service) => service.slug == slug).firstOrNull;
}

class ServiceDetail {
  const ServiceDetail({
    required this.name,
    required this.intro,
    required this.description,
    required this.steps,
  });
  final String name, intro, description, steps;
}

class DictionaryCountry {
  const DictionaryCountry({
    required this.id,
    required this.name,
    required this.acquisition,
    required this.loss,
    required this.sources,
  });

  final int id;
  final DictionaryText name, acquisition, loss;
  final String sources;
}

class DictionaryText {
  const DictionaryText(this.english, this.arabic);
  final String english, arabic;
  String label(bool rtl) {
    if (rtl && arabic.isNotEmpty) return arabic;
    return english.isEmpty ? arabic : english;
  }
}
