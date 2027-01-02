part of 'appointment_agents_bloc.dart';

sealed class AppointmentAgentsState {
  const AppointmentAgentsState();
}

final class AppointmentAgentsInitial extends AppointmentAgentsState {
  const AppointmentAgentsInitial();
}

final class AppointmentAgentsLoading extends AppointmentAgentsState {
  const AppointmentAgentsLoading();
}

final class AppointmentAgentsSuccessful extends AppointmentAgentsState {
  const AppointmentAgentsSuccessful(this.agents);
  final List<AppointmentAgent> agents;
}

final class AppointmentAgentsEmpty extends AppointmentAgentsState {
  const AppointmentAgentsEmpty();
}

final class AppointmentAgentsFailure extends AppointmentAgentsState {
  const AppointmentAgentsFailure();
}
