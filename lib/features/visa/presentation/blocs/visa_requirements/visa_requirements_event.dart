part of 'visa_requirements_bloc.dart';

sealed class VisaRequirementsEvent {}

final class VisaRequirementsRequested extends VisaRequirementsEvent {
  VisaRequirementsRequested(this.request);
  final VisaCheckRequest request;
}
