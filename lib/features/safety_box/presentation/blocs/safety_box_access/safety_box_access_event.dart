part of 'safety_box_access_bloc.dart';

sealed class SafetyBoxAccessEvent {}

final class SafetyBoxAccessRequested extends SafetyBoxAccessEvent {}

/// PIN creation has already been confirmed by a fresh profile read.
final class SafetyBoxPinCreated extends SafetyBoxAccessEvent {}
