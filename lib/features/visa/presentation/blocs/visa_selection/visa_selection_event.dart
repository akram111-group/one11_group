part of 'visa_selection_bloc.dart';

sealed class VisaSelectionEvent {}

final class VisaSelectionRequested extends VisaSelectionEvent {}

final class VisaCountrySelected extends VisaSelectionEvent {
  VisaCountrySelected(this.field, this.id);
  final VisaField field;
  final String? id;
}
