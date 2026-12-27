part of 'appointment_details_bloc.dart';

sealed class AppointmentDetailsEvent {
  const AppointmentDetailsEvent();
}

final class AppointmentDetailsFetchRequested extends AppointmentDetailsEvent {
  const AppointmentDetailsFetchRequested({
    required this.revision,
    required this.id,
    this.appointment,
    this.calendar,
  });
  final String id;
  final int revision;
  final Appointment? appointment;
  final AppointmentsBloc? calendar;
}
