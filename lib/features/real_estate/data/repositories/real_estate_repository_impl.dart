import '../../../../core/data/utils/network/pending_reads.dart';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/domain/utils/catalogue_preview.dart';
import '../../domain/repositories/real_estate_repository.dart';
import '../datasources/local/property_country_directory.dart';
import '../datasources/real_estate_remote_datasource.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../domain/entities/property.dart';

@LazySingleton(as: RealEstateRepository)
class RealEstateRepositoryImpl extends BaseRepositoryImpl
    implements RealEstateRepository, CataloguePreview<Property> {
  RealEstateRepositoryImpl(this.remote, this.configuration);
  final RealEstateRemoteDataSource remote;
  final Configuration configuration;
  PropertyCatalogue? _latest;

  @override
  Property? previewFor(String id) =>
      _latest?.properties.where((item) => item.id == id).firstOrNull;

  final _listings = PendingReads<String?, List<ApiRow>>();
  Future<List<ApiRow>> _list([String? country]) =>
      _listings.run(country, () => _loadList(country));

  Future<List<ApiRow>> _loadList(String? country) async {
    final listings = <int, ApiRow>{};
    for (var page = 1; ; page++) {
      final data = row(apiBody(await remote.listings(country, page, 50)));
      final last = positiveId(data['last_page']);
      if (positiveId(data['current_page']) != page) {
        throw const FormatException('Unexpected page');
      }
      final before = listings.length;
      for (final item in rows(data['data'])) {
        listings[positiveId(item['id'])] = item;
      }
      if (page >= last) break;
      if (before == listings.length) {
        throw const FormatException('Property pagination stalled');
      }
    }
    return listings.values.toList();
  }

  String _code(ApiRow item) {
    final code = requiredText(row(item['country'])['code']);
    if (!RegExp(r'^[a-zA-Z]{2}$').hasMatch(code)) {
      throw const FormatException('Invalid country code');
    }
    return code;
  }

  PropertyText _label(ApiRow data, String key) {
    final english = plainText(data['${key}_en']);
    final arabic = plainText(data['${key}_ar']);
    return PropertyText(
      english.isEmpty ? arabic : english,
      arabic.isEmpty ? english : arabic,
    );
  }

  List<Uri> _photos(ApiRow item) {
    final photos = item['photos'] is List
        ? rows(item['photos'])
        : [if (item['photo'] is ApiRow) row(item['photo'])];
    final result = <Uri>{};
    for (final photo in photos) {
      // Public cards can return a private bucket URL. Use the same file
      // endpoint and cache key as the gallery for managed property photos.
      final path = stringField(photo['url']);
      final file = apiImage(path, configuration.baseUrl);
      final url = path.startsWith('property_photos/') && file != null
          ? file
          : apiImage(photo['full_url'], configuration.baseUrl) ?? file;
      if (url != null) result.add(url);
    }
    return result.toList(growable: false);
  }

  PropertyCountry _country(List<ApiRow> group) {
    final first = group.first;
    final id = _code(first);
    return PropertyCountry(
      id: id,
      name: _label(row(first['country']), 'name'),
      flag: countryFlag(id.toUpperCase()),
      image: group.expand(_photos).firstOrNull ?? Uri(),
      propertyCount: group.length,
      searchTerms: {
        id,
        for (final item in group)
          if (item['community'] is ApiRow) ...[
            _label(row(item['community']), 'name').english,
            _label(row(item['community']), 'name').arabic,
          ],
      }.toList(growable: false),
      minimum: 0,
      currency: '',
      programme: const PropertyText('', ''),
    );
  }

  @override
  Future<Either<Failure, List<PropertyCountry>>> getCountries() =>
      request(() async {
        final groups = <String, List<ApiRow>>{};
        for (final item in await _list()) {
          (groups[_code(item)] ??= []).add(item);
        }
        return List.unmodifiable(groups.values.map(_country));
      });

  @override
  Future<Either<Failure, PropertyCatalogue>> getProperties(String countryId) =>
      request(() async {
        if (!RegExp(r'^[a-zA-Z]{2}$').hasMatch(countryId)) {
          throw const FormatException('Invalid property country');
        }
        final items = await _list(countryId);
        if (items.any(
          (i) => _code(i).toUpperCase() != countryId.toUpperCase(),
        )) {
          throw const FormatException('Unexpected country');
        }
        final country = items.isEmpty
            ? PropertyCountryDirectory.empty(countryId)
            : _country(items);
        return _latest = PropertyCatalogue(
          country: country,
          properties: items.map(_property).toList(),
        );
      });

  @override
  Future<Either<Failure, PropertyDetail>> getProperty(
    String propertyId,
  ) => request(() async {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(propertyId)) {
      throw const FormatException('Invalid property slug');
    }
    final response = row(apiBody(await remote.detail(propertyId)));
    final data = row(response['data']);
    // The public Postman route resolves a slug first, then a numeric ID.
    if (response['success'] != true ||
        (data['slug'] != propertyId && data['id']?.toString() != propertyId)) {
      throw const FormatException('Unexpected property');
    }
    return PropertyDetail(country: _country([data]), property: _property(data));
  });

  Property _property(ApiRow item) {
    final country = _label(row(item['country']), 'name');
    final communityName = item['community'] is ApiRow
        ? _label(row(item['community']), 'name')
        : null;
    final community = communityName?.english.isEmpty == true
        ? null
        : communityName;
    final title = _label(item, 'title');
    final description = _label(item, 'description');
    final photos = _photos(item);
    final rent =
        item['price_type'] == 'rent' ||
        item['offering_type'] == 'RR' ||
        item['offering_type'] == 'CR';
    final value = rent ? item['rent_amount'] ?? item['price'] : item['price'];
    final price = num.tryParse('$value');
    final priceHidden =
        item['price_on_application'] == true ||
        item['price_on_application'] == 1 ||
        item['price_on_application'] == '1';
    return Property(
      id: stringField(item['slug']).isEmpty
          ? positiveId(item['id']).toString()
          : requiredText(item['slug']),
      countryId: _code(item),
      title: title.english.isEmpty
          ? PropertyText(
              requiredText(item['property_name']),
              requiredText(item['property_name']),
            )
          : title,
      reference: stringField(item['reference_number']).isEmpty
          ? null
          : stringField(item['reference_number']),
      community: community,
      location: community ?? country,
      description: description.english.isEmpty ? null : description,
      status: rent ? PropertyStatus.rent : PropertyStatus.sale,
      type: switch (item['property_type']) {
        'AP' => PropertyType.apartment,
        'VH' || 'VI' || 'V' => PropertyType.villa,
        'TH' || 'H' => PropertyType.house,
        _ => PropertyType.other,
      },
      typeLabel: stringField(item['property_type_name']),
      bedrooms: int.tryParse('${item['bedroom']}'),
      bathrooms: int.tryParse('${item['bathroom']}'),
      area: num.tryParse('${item['size']}'),
      price: priceHidden || price == null || !price.isFinite || price <= 0
          ? null
          : price,
      currency: stringField(item['currency']).toUpperCase(),
      rentFrequency: stringField(item['rent_frequency']),
      images: photos,
      // The list endpoint sends a cover only, not the gallery length.
      sourcePhotoCount: item['photos'] is List ? photos.length : null,
      residencyEligible: false,
    );
  }
}
