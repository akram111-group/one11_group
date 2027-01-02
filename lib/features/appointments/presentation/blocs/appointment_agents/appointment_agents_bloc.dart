import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/appointment_request.dart';
import '../../../domain/repositories/appointment_booking_repository.dart';

part 'appointment_agents_event.dart';
part 'appointment_agents_state.dart';

@injectable
class AppointmentAgentsBloc
    extends Bloc<AppointmentAgentsEvent, AppointmentAgentsState> {
  AppointmentAgentsBloc({@factoryParam required this.repository})
    : super(const AppointmentAgentsInitial()) {
    on<AppointmentAgentsFetchRequested>(_onFetchRequested);
  }

  final AppointmentBookingRepository repository;

  Future<void> _onFetchRequested(
    AppointmentAgentsFetchRequested event,
    Emitter<AppointmentAgentsState> emit,
  ) async {
    if (state is AppointmentAgentsLoading) return;
    emit(const AppointmentAgentsLoading());
    final result = await repository.agents();
    if (isClosed || emit.isDone) return;
    result.fold(
      (_) => emit(const AppointmentAgentsFailure()),
      (agents) => emit(
        agents.isEmpty
            ? const AppointmentAgentsEmpty()
            : AppointmentAgentsSuccessful(agents),
      ),
    );
  }
}
