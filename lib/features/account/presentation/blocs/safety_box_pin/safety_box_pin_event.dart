part of 'safety_box_pin_bloc.dart';

sealed class SafetyBoxPinEvent {}

final class SafetyBoxPinSaveRequested extends SafetyBoxPinEvent {
  SafetyBoxPinSaveRequested(this.pin);
  final SafetyBoxPin pin;
}
