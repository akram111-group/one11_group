part of 'safety_box_access_bloc.dart';

sealed class SafetyBoxAccessState {
  const SafetyBoxAccessState([this.data]);

  final SafetyBoxPinStatus? data;
  Failure? get failure => null;
}

final class SafetyBoxAccessInitial extends SafetyBoxAccessState {
  const SafetyBoxAccessInitial();
}

final class SafetyBoxAccessLoading extends SafetyBoxAccessState {
  const SafetyBoxAccessLoading([super.data]);
}

final class SafetyBoxAccessSuccessful extends SafetyBoxAccessState {
  const SafetyBoxAccessSuccessful(SafetyBoxPinStatus super.data);
}

final class SafetyBoxAccessFailure extends SafetyBoxAccessState {
  const SafetyBoxAccessFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
