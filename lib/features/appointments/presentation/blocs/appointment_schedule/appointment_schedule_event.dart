part of 'appointment_schedule_bloc.dart';

sealed class AppointmentScheduleEvent {
  const AppointmentScheduleEvent();
}

final class ScheduleFetchRequested extends AppointmentScheduleEvent {
  const ScheduleFetchRequested();
}

final class ScheduleSubmitRequested extends AppointmentScheduleEvent {
  const ScheduleSubmitRequested(this.request, this.document);
  final ScheduleRequest request;
  final ApplicationFile? document;
}

final class ScheduleServicesRequested extends AppointmentScheduleEvent {
  const ScheduleServicesRequested();
}
