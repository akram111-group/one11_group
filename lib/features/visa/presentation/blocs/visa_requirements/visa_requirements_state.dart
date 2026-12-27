part of 'visa_requirements_bloc.dart';

sealed class VisaRequirementsState {
  const VisaRequirementsState([this.data]);

  final VisaRequirementsOutcome? data;
  Failure? get failure => null;
}

final class VisaRequirementsInitial extends VisaRequirementsState {
  const VisaRequirementsInitial();
}

final class VisaRequirementsLoading extends VisaRequirementsState {
  const VisaRequirementsLoading([super.data]);
}

final class VisaRequirementsSuccessful extends VisaRequirementsState {
  const VisaRequirementsSuccessful(VisaRequirementsOutcome super.data);
}

final class VisaRequirementsFailure extends VisaRequirementsState {
  const VisaRequirementsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
