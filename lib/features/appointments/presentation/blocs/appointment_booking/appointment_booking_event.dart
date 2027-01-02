part of 'appointment_booking_bloc.dart';

sealed class AppointmentBookingEvent {
  const AppointmentBookingEvent();
}

final class AppointmentBookingSubmitted extends AppointmentBookingEvent {
  const AppointmentBookingSubmitted({required this.request});
  final AppointmentRequest request;
}
