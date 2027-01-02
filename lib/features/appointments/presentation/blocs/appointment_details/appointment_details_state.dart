part of 'appointment_details_bloc.dart';

sealed class AppointmentDetailsState {
  const AppointmentDetailsState([this.data]);

  final Appointment? data;
  Failure? get failure => null;
}

final class AppointmentDetailsInitial extends AppointmentDetailsState {
  const AppointmentDetailsInitial();
}

final class AppointmentDetailsLoading extends AppointmentDetailsState {
  const AppointmentDetailsLoading([super.data]);
}

final class AppointmentDetailsSuccessful extends AppointmentDetailsState {
  const AppointmentDetailsSuccessful(Appointment super.data);
}

final class AppointmentDetailsFailure extends AppointmentDetailsState {
  const AppointmentDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
