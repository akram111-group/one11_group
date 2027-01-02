part of 'application_details_bloc.dart';

sealed class ApplicationDetailsState {
  const ApplicationDetailsState([this.data]);

  final ApplicationRecord? data;
  Failure? get failure => null;
}

final class ApplicationDetailsInitial extends ApplicationDetailsState {
  const ApplicationDetailsInitial();
}

final class ApplicationDetailsLoading extends ApplicationDetailsState {
  const ApplicationDetailsLoading([super.data]);
}

final class ApplicationDetailsSuccessful extends ApplicationDetailsState {
  const ApplicationDetailsSuccessful(ApplicationRecord super.data);
}

final class ApplicationDetailsFailure extends ApplicationDetailsState {
  const ApplicationDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
