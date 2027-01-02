/// Public catalogue values; API DTOs can map to these without changing widgets.
class PropertyText {
  const PropertyText(this.english, this.arabic);
  final String english, arabic;
  String label(bool rtl) => rtl ? arabic : english;
}

enum PropertyStatus { sale, rent }

enum PropertyType { apartment, villa, house, other }

enum PropertyFilter { all, sale, rent, apartment, villa, house }

class PropertyCountry {
  const PropertyCountry({
    required this.id,
    required this.name,
    required this.flag,
    required this.image,
    required this.propertyCount,
    required this.minimum,
    required this.currency,
    required this.programme,
    this.searchTerms = const [],
  });
  final String id, flag, currency;
  final PropertyText name, programme;
  final Uri image;
  final int propertyCount, minimum;
  final List<String> searchTerms;
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        [
          name.english,
          name.arabic,
          ...searchTerms,
        ].any((value) => value.toLowerCase().contains(q));
  }
}

class Property {
  Property({
    required this.id,
    required this.countryId,
    required this.title,
    required this.location,
    required this.price,
    required this.currency,
    required this.status,
    required this.type,
    this.typeLabel = '',
    this.rentFrequency = 'monthly',
    required this.bedrooms,
    required this.bathrooms,
    required this.area,
    required List<Uri> images,
    required this.sourcePhotoCount,
    required this.residencyEligible,
    this.description,
    this.reference,
    this.community,
    this.city,
    this.eligibility,
    this.canonicalUrl,
  }) : images = List.unmodifiable(images);
  final String id, countryId, currency;
  final PropertyText title, location;
  final String typeLabel, rentFrequency;
  final int? bedrooms, bathrooms;
  final num? price, area;
  final int? sourcePhotoCount;
  final PropertyStatus status;
  final PropertyType type;
  final bool residencyEligible;
  final List<Uri> images;
  final PropertyText? description, community, city, eligibility;
  final String? reference;
  final Uri? canonicalUrl;
  bool matches(PropertyFilter filter) => switch (filter) {
    PropertyFilter.all => true,
    PropertyFilter.sale => status == PropertyStatus.sale,
    PropertyFilter.rent => status == PropertyStatus.rent,
    PropertyFilter.apartment => type == PropertyType.apartment,
    PropertyFilter.villa => type == PropertyType.villa,
    PropertyFilter.house => type == PropertyType.house,
  };
}

class PropertyCatalogue {
  PropertyCatalogue({required this.country, required List<Property> properties})
    : properties = List.unmodifiable(properties);
  final PropertyCountry country;
  final List<Property> properties;
}

class PropertyDetail {
  const PropertyDetail({required this.country, required this.property});
  final PropertyCountry country;
  final Property property;
}
