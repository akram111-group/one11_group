class ServiceCategory {
  const ServiceCategory(this.id, {this.english = '', this.arabic = ''});
  final String id, english, arabic;

  // Local section for rows with no matching API category. Never sent as a filter.
  static const other = ServiceCategory('other');
  static const immigration = ServiceCategory('immigration');
  static const documents = ServiceCategory('documents');
  static const wealth = ServiceCategory('wealth');
  static const legal = ServiceCategory('legal');

  @override
  bool operator ==(Object other) => other is ServiceCategory && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

enum ServiceAction { details, visaInformation }

class CatalogueService {
  CatalogueService({
    required this.id,
    this.serviceId,
    required this.name,
    required this.arabicName,
    required this.category,
    required this.image,
    this.featured = false,
    this.action = ServiceAction.details,
    List<String> keywords = const [],
  }) : keywords = List.unmodifiable(keywords);
  final String id, name, arabicName;
  final int? serviceId;
  final ServiceCategory category;
  final Uri? image;
  final bool featured;
  final ServiceAction action;
  final List<String> keywords;
  String label(bool rtl) => rtl && arabicName.isNotEmpty ? arabicName : name;
}

class ServiceCatalogue {
  ServiceCatalogue({
    required List<CatalogueService> services,
    List<ServiceCategory>? categories,
  }) : services = List.unmodifiable(services),
       categories = List.unmodifiable(
         categories ?? services.map((s) => s.category).toSet(),
       );
  final List<ServiceCategory> categories;
  final List<CatalogueService> services;
}
