part of 'application_intake_options_bloc.dart';

sealed class ApplicationIntakeOptionsState {
  const ApplicationIntakeOptionsState([this.data]);

  final IntakeOptions? data;
  Failure? get failure => null;
}

final class ApplicationIntakeOptionsInitial
    extends ApplicationIntakeOptionsState {
  const ApplicationIntakeOptionsInitial();
}

final class ApplicationIntakeOptionsLoading
    extends ApplicationIntakeOptionsState {
  const ApplicationIntakeOptionsLoading([super.data]);
}

final class ApplicationIntakeOptionsSuccessful
    extends ApplicationIntakeOptionsState {
  const ApplicationIntakeOptionsSuccessful(IntakeOptions super.data);
}

final class ApplicationIntakeOptionsFailure
    extends ApplicationIntakeOptionsState {
  const ApplicationIntakeOptionsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
