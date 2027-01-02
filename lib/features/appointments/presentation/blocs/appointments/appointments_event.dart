part of 'appointments_bloc.dart';

sealed class AppointmentsEvent {}

final class AppointmentsStarted extends AppointmentsEvent {
  AppointmentsStarted({required this.authenticated});
  final bool authenticated;
}

final class AppointmentsTodayUpdated extends AppointmentsEvent {}

final class AppointmentsListRequested extends AppointmentsEvent {
  AppointmentsListRequested({this.refresh = false});
  final bool refresh;
}

final class AppointmentsRefreshRequested extends AppointmentsEvent {}

final class AppointmentsDayRequested extends AppointmentsEvent {
  AppointmentsDayRequested(this.day);
  final DateTime day;
}

final class AppointmentsMonthChanged extends AppointmentsEvent {
  AppointmentsMonthChanged(this.delta);
  final int delta;
}

final class AppointmentsDaySelected extends AppointmentsEvent {
  AppointmentsDaySelected(this.day);
  final DateTime day;
}

final class AppointmentsDayRetryRequested extends AppointmentsEvent {}
