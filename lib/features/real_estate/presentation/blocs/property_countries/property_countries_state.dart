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

  Map<String, dynamic> toJson() => {
    'countries': [
      for (final country in data!)
        {
          'id': country.id,
          'name': [country.name.english, country.name.arabic],
          'flag': country.flag,
          'image': country.image.hasQuery || country.image.userInfo.isNotEmpty
              ? ''
              : country.image.toString(),
          'propertyCount': country.propertyCount,
          'minimum': country.minimum,
          'currency': country.currency,
          'programme': [country.programme.english, country.programme.arabic],
          'searchTerms': country.searchTerms,
        },
    ],
  };

  static PropertyCountriesSuccessful? fromJson(Map<String, dynamic> json) {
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
            (image.isNotEmpty &&
                (uri.scheme != 'https' ||
                    uri.host.isEmpty ||
                    uri.hasQuery ||
                    uri.userInfo.isNotEmpty))) {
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
