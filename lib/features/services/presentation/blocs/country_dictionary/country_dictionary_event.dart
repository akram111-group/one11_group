part of 'country_dictionary_bloc.dart';

sealed class CountryDictionaryEvent {
  const CountryDictionaryEvent();
}

final class CountryDictionaryRequested extends CountryDictionaryEvent {
  const CountryDictionaryRequested();
}
