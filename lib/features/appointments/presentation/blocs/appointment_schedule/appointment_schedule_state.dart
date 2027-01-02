part of 'appointment_schedule_bloc.dart';

sealed class AppointmentScheduleState {
  const AppointmentScheduleState();
}

final class ScheduleInitial extends AppointmentScheduleState {
  const ScheduleInitial();
}

final class ScheduleLoading extends AppointmentScheduleState {
  const ScheduleLoading();
}

final class ScheduleLoadFailure extends AppointmentScheduleState {
  const ScheduleLoadFailure(this.failure);
  final Failure failure;
}

final class ScheduleReady extends AppointmentScheduleState {
  const ScheduleReady(
    this.options, {
    this.failure,
    this.servicesFailure,
    this.loadingServices = false,
  });
  final Failure? servicesFailure;
  final bool loadingServices;
  final ScheduleOptions options;
  final Failure? failure;
}

final class ScheduleSending extends AppointmentScheduleState {
  const ScheduleSending(this.options);
  final ScheduleOptions options;
}

final class ScheduleSubmitted extends AppointmentScheduleState {
  const ScheduleSubmitted(this.reference, this.day);
  final String reference;
  final DateTime day;
}

final class ScheduleUncertain extends AppointmentScheduleState {
  const ScheduleUncertain(this.day);
  final DateTime day;
}
