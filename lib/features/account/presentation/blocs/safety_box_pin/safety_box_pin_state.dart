part of 'safety_box_pin_bloc.dart';

sealed class SafetyBoxPinState {
  const SafetyBoxPinState([this.data]);

  final SafetyBoxPinStatus? data;
  Failure? get failure => null;
}

final class SafetyBoxPinInitial extends SafetyBoxPinState {
  const SafetyBoxPinInitial();
}

final class SafetyBoxPinLoading extends SafetyBoxPinState {
  const SafetyBoxPinLoading([super.data]);
}

final class SafetyBoxPinSuccessful extends SafetyBoxPinState {
  const SafetyBoxPinSuccessful(SafetyBoxPinStatus super.data);
}

final class SafetyBoxPinFailure extends SafetyBoxPinState {
  const SafetyBoxPinFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
