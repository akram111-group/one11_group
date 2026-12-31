part of 'appointment_booking_bloc.dart';

sealed class AppointmentBookingState {
  const AppointmentBookingState([this.data]);

  final AppointmentRequestResult? data;
  Failure? get failure => null;
}

final class AppointmentBookingInitial extends AppointmentBookingState {
  const AppointmentBookingInitial();
}

final class AppointmentBookingLoading extends AppointmentBookingState {
  const AppointmentBookingLoading([super.data]);
}

final class AppointmentBookingSuccessful extends AppointmentBookingState {
  const AppointmentBookingSuccessful(
    AppointmentRequestResult super.data,
    this.request,
  );
  final AppointmentRequest request;
}

final class AppointmentBookingFailure extends AppointmentBookingState {
  const AppointmentBookingFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
