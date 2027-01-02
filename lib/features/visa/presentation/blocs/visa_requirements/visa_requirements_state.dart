part of 'visa_requirements_bloc.dart';

sealed class VisaRequirementsState {
  const VisaRequirementsState();
}

final class VisaRequirementsInitial extends VisaRequirementsState {
  const VisaRequirementsInitial();
}

final class VisaRequirementsLoading extends VisaRequirementsState {
  const VisaRequirementsLoading();
}

final class VisaRequirementsSuccessful extends VisaRequirementsState {
  const VisaRequirementsSuccessful(this.request, this.requirements);
  final VisaCheckRequest request;
  final VisaRequirements requirements;
}

final class VisaRequirementsEmpty extends VisaRequirementsState {
  const VisaRequirementsEmpty(this.request);
  final VisaCheckRequest request;
}

final class VisaRequirementsFailure extends VisaRequirementsState {
  const VisaRequirementsFailure(this.request, this.failure);
  final VisaCheckRequest request;
  final Failure failure;
}
