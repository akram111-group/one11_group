part of 'appointment_booking_options_bloc.dart';

sealed class AppointmentBookingOptionsState {
  const AppointmentBookingOptionsState([this.data]);

  final List<ApplicationRecord>? data;
  Failure? get failure => null;
}

final class AppointmentBookingOptionsInitial
    extends AppointmentBookingOptionsState {
  const AppointmentBookingOptionsInitial();
}

final class AppointmentBookingOptionsLoading
    extends AppointmentBookingOptionsState {
  const AppointmentBookingOptionsLoading([super.data]);
}

final class AppointmentBookingOptionsSuccessful
    extends AppointmentBookingOptionsState {
  const AppointmentBookingOptionsSuccessful(List<ApplicationRecord> super.data);
}

final class AppointmentBookingOptionsFailure
    extends AppointmentBookingOptionsState {
  const AppointmentBookingOptionsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class AppointmentBookingOptionsEmpty
    extends AppointmentBookingOptionsSuccessful {
  const AppointmentBookingOptionsEmpty() : super(const []);
}

final class AppointmentBookingDirectReady
    extends AppointmentBookingOptionsState {
  const AppointmentBookingDirectReady(this.client) : super(const []);
  final AccountOverview client;
}
