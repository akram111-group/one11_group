part of 'application_fees_bloc.dart';

sealed class ApplicationFeesState {
  const ApplicationFeesState([this.data]);

  final List<ApplicationFee>? data;
  Failure? get failure => null;
}

final class ApplicationFeesInitial extends ApplicationFeesState {
  const ApplicationFeesInitial();
}

final class ApplicationFeesLoading extends ApplicationFeesState {
  const ApplicationFeesLoading([super.data]);
}

final class ApplicationFeesSuccessful extends ApplicationFeesState {
  const ApplicationFeesSuccessful(List<ApplicationFee> super.data);
}

final class ApplicationFeesFailure extends ApplicationFeesState {
  const ApplicationFeesFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class ApplicationFeesEmpty extends ApplicationFeesSuccessful {
  const ApplicationFeesEmpty() : super(const []);
}
