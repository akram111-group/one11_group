part of 'property_countries_bloc.dart';

sealed class PropertyCountriesState {
  const PropertyCountriesState([this.data]);

  final List<PropertyCountry>? data;
  Failure? get failure => null;
}

final class PropertyCountriesInitial extends PropertyCountriesState {
  const PropertyCountriesInitial();
}

final class PropertyCountriesLoading extends PropertyCountriesState {
  const PropertyCountriesLoading([super.data]);
}

final class PropertyCountriesSuccessful extends PropertyCountriesState {
  const PropertyCountriesSuccessful(List<PropertyCountry> super.data);

  // Allow the stable public property file route, never a signed redirect.
  static bool _cacheable(Uri uri, String baseUrl) {
    if (uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment) {
      return false;
    }
    if (!uri.hasQuery) return true;
    final file = uri.queryParameters['file'];
    if (file == null ||
        !file.startsWith('property_photos/') ||
        file.contains('?') ||
        file.contains('#') ||
        file.split('/').contains('..')) {
      return false;
    }
    return uri ==
        Uri.parse(
          baseUrl,
        ).resolve('open-file').replace(queryParameters: {'file': file});
  }

  Map<String, dynamic> toJson(String baseUrl) => {
    'countries': [
      for (final country in data!)
        {
          'id': country.id,
          'name': [country.name.english, country.name.arabic],
          'flag': country.flag,
          'image': _cacheable(country.image, baseUrl)
              ? country.image.toString()
              : '',
          'propertyCount': country.propertyCount,
          'minimum': country.minimum,
          'currency': country.currency,
          'programme': [country.programme.english, country.programme.arabic],
          'searchTerms': country.searchTerms,
        },
    ],
  };

  static PropertyCountriesSuccessful? fromJson(
    Map<String, dynamic> json,
    String baseUrl,
  ) {
    final rows = json['countries'];
    if (rows is! List || rows.isEmpty) return null;
    final countries = <PropertyCountry>[];
    final ids = <String>{};
    for (final row in rows) {
      if (row case {
        'id': String id,
        'name': [String english, String arabic],
        'flag': String flag,
        'image': String image,
        'propertyCount': int count,
        'minimum': int minimum,
        'currency': String currency,
        'programme': [String programmeEn, String programmeAr],
        'searchTerms': List terms,
      }) {
        final uri = Uri.tryParse(image);
        if (id.trim().isEmpty ||
            !ids.add(id) ||
            (english.trim().isEmpty && arabic.trim().isEmpty) ||
            count < 0 ||
            minimum < 0 ||
            terms.any((term) => term is! String) ||
            uri == null ||
            (image.isNotEmpty && !_cacheable(uri, baseUrl))) {
          return null;
        }
        countries.add(
          PropertyCountry(
            id: id,
            name: PropertyText(english, arabic),
            flag: flag,
            image: uri,
            propertyCount: count,
            minimum: minimum,
            currency: currency,
            programme: PropertyText(programmeEn, programmeAr),
            searchTerms: List<String>.unmodifiable(terms),
          ),
        );
      } else {
        return null;
      }
    }
    return PropertyCountriesSuccessful(List.unmodifiable(countries));
  }
}

final class PropertyCountriesFailure extends PropertyCountriesState {
  const PropertyCountriesFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class PropertyCountriesEmpty extends PropertyCountriesSuccessful {
  const PropertyCountriesEmpty() : super(const []);
}
