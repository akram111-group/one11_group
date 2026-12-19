enum ServiceCategory { immigration, documents, wealth, legal }

enum ServiceAction { details, visaInformation }

class CatalogueService {
  CatalogueService({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.category,
    required this.image,
    this.featured = false,
    this.action = ServiceAction.details,
    List<String> keywords = const [],
  }) : keywords = List.unmodifiable(keywords);
  final String id, name, arabicName;
  final ServiceCategory category;
  final Uri image;
  final bool featured;
  final ServiceAction action;
  final List<String> keywords;
  String label(bool rtl) => rtl ? arabicName : name;
}

class ServiceCatalogue {
  ServiceCatalogue({required List<CatalogueService> services})
    : services = List.unmodifiable(services);
  final List<CatalogueService> services;
}
