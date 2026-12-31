part of 'appointment_agents_bloc.dart';

sealed class AppointmentAgentsEvent {
  const AppointmentAgentsEvent();
}

final class AppointmentAgentsFetchRequested extends AppointmentAgentsEvent {
  const AppointmentAgentsFetchRequested();
}
