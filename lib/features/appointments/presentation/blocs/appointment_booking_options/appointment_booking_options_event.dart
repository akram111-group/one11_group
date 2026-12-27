part of 'appointment_booking_options_bloc.dart';

sealed class AppointmentBookingOptionsEvent {
  const AppointmentBookingOptionsEvent();
}

final class AppointmentBookingOptionsFetchRequested
    extends AppointmentBookingOptionsEvent {
  const AppointmentBookingOptionsFetchRequested({required this.original});
  final Appointment? original;
}
