part of 'services_bloc.dart';

sealed class ServicesEvent {}

final class ServicesQueryChanged extends ServicesEvent {
  ServicesQueryChanged(this.input);
  final String input;
}

final class ServicesCategorySelected extends ServicesEvent {
  ServicesCategorySelected(this.value);
  final ServiceCategory? value;
}

final class ServicesFiltersCleared extends ServicesEvent {}

final class ServicesRequested extends ServicesEvent {
  ServicesRequested({this.fresh = false});
  final bool fresh;
}

final class ServicesRetryRequested extends ServicesEvent {}
