part of 'home_search_bloc.dart';

sealed class HomeSearchEvent {}

final class HomeSearchQueryChanged extends HomeSearchEvent {
  HomeSearchQueryChanged(this.value);
  final String value;
}

final class HomeSearchSubmitted extends HomeSearchEvent {}

final class HomeSearchRetryRequested extends HomeSearchEvent {}

final class HomeSearchNextPageRequested extends HomeSearchEvent {}
