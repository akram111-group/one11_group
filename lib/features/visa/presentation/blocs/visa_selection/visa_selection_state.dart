part of 'visa_selection_bloc.dart';

class VisaSelectionData {
  const VisaSelectionData(this.options, this.selection);
  final VisaOptions options;
  final VisaSelection selection;
  VisaCountry? country(VisaField field) => options
      .choices(field)
      .where((country) => country.id == selection.id(field))
      .firstOrNull;
  VisaCheckRequest? get request {
    final passport = country(VisaField.passport),
        destination = country(VisaField.destination);
    if (passport == null || destination == null) return null;
    return VisaCheckRequest(
      passport: passport,
      destination: destination,
      residencyPermit: country(VisaField.residency),
    );
  }
}

sealed class VisaSelectionState {
  const VisaSelectionState([this.data]);

  final VisaSelectionData? data;
  Failure? get failure => null;
}

final class VisaSelectionInitial extends VisaSelectionState {
  const VisaSelectionInitial();
}

final class VisaSelectionLoading extends VisaSelectionState {
  const VisaSelectionLoading([super.data]);
}

final class VisaSelectionSuccessful extends VisaSelectionState {
  const VisaSelectionSuccessful(VisaSelectionData super.data);
}

final class VisaSelectionFailure extends VisaSelectionState {
  const VisaSelectionFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
