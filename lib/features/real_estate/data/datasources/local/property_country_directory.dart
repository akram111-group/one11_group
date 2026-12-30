import 'dart:ui' show Locale;

import 'package:country_picker/country_picker.dart';

import '../../../../../core/data/utils/api_fields.dart';
import '../../../domain/entities/property.dart';

/// The public Real Estate catalogue only includes markets with inventory.
/// Search can also select a country that has no listings yet.
abstract final class PropertyCountryDirectory {
  static final _english = CountryLocalizations(const Locale('en'));
  static final _arabic = CountryLocalizations(const Locale('ar'));
  static final _countries = {
    for (final country in CountryService().getAll())
      country.countryCode: empty(country.countryCode),
  };

  static PropertyCountry empty(String id) {
    final code = id.toUpperCase();
    final name = _english.countryName(countryCode: code) ?? code;
    return PropertyCountry(
      id: id,
      name: PropertyText(name, _arabic.countryName(countryCode: code) ?? name),
      flag: countryFlag(code),
      image: Uri(),
      propertyCount: 0,
      minimum: 0,
      currency: '',
      programme: const PropertyText('', ''),
      searchTerms: [
        code,
        if (code == 'AE') 'UAE',
        if (code == 'GB') 'UK',
        if (code == 'US') 'USA',
        if (code == 'TR') 'Türkiye',
      ],
    );
  }

  static List<PropertyCountry> choices(List<PropertyCountry> available) {
    final byCode = Map.of(_countries);
    for (final country in available) {
      // Design fixtures use slugs, while the API supplies two-letter codes.
      final code = country.id.length == 2
          ? country.id.toUpperCase()
          : _countries.values
                    .where((item) => item.flag == country.flag)
                    .firstOrNull
                    ?.id ??
                country.id;
      byCode[code] = country;
    }
    return byCode.values.toList();
  }

  static Iterable<String> searchTerms(PropertyCountry country) => [
    country.name.english,
    country.name.arabic,
    country.id,
    ...country.searchTerms,
    ...?_countries[country.id.toUpperCase()]?.searchTerms,
  ];
}
