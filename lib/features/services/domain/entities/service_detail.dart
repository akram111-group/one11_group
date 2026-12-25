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
