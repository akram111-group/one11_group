part of 'country_dictionary_bloc.dart';

sealed class CountryDictionaryState {
  const CountryDictionaryState([this.data]);

  final List<DictionaryCountry>? data;
  Failure? get failure => null;
}

final class CountryDictionaryInitial extends CountryDictionaryState {
  const CountryDictionaryInitial();
}

final class CountryDictionaryLoading extends CountryDictionaryState {
  const CountryDictionaryLoading([super.data]);
}

final class CountryDictionarySuccessful extends CountryDictionaryState {
  const CountryDictionarySuccessful(List<DictionaryCountry> super.data);

  Map<String, dynamic> toJson() {
    List<String> text(DictionaryText value) => [value.english, value.arabic];
    return {
      'countries': [
        for (final c in data!)
          {
            'id': c.id,
            'name': text(c.name),
            'acquisition': text(c.acquisition),
            'loss': text(c.loss),
            'sources': c.sources,
          },
      ],
    };
  }

  static CountryDictionarySuccessful? fromJson(Map<String, dynamic> json) {
    final rows = json['countries'];
    if (rows is! List || rows.isEmpty) return null;
    final countries = <DictionaryCountry>[];
    final ids = <int>{};
    for (final row in rows) {
      if (row case {
        'id': int id,
        'name': [String en, String ar],
        'acquisition': [String getEn, String getAr],
        'loss': [String lossEn, String lossAr],
        'sources': String sources,
      }) {
        if (id <= 0 ||
            !ids.add(id) ||
            (en.trim().isEmpty && ar.trim().isEmpty)) {
          return null;
        }
        countries.add(
          DictionaryCountry(
            id: id,
            name: DictionaryText(en, ar),
            acquisition: DictionaryText(getEn, getAr),
            loss: DictionaryText(lossEn, lossAr),
            sources: sources,
          ),
        );
      } else {
        return null;
      }
    }
    return CountryDictionarySuccessful(List.unmodifiable(countries));
  }
}

final class CountryDictionaryFailure extends CountryDictionaryState {
  const CountryDictionaryFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class CountryDictionaryEmpty extends CountryDictionarySuccessful {
  const CountryDictionaryEmpty() : super(const []);
}
