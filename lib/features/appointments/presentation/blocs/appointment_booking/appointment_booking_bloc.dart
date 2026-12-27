import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/appointment_request.dart';
import '../../../domain/repositories/appointment_booking_repository.dart';

part 'appointment_booking_event.dart';
part 'appointment_booking_state.dart';

@injectable
class AppointmentBookingBloc
    extends Bloc<AppointmentBookingEvent, AppointmentBookingState> {
  AppointmentBookingBloc({
    @factoryParam required this.appointmentBookingRepository,
  }) : super(const AppointmentBookingInitial()) {
    on<AppointmentBookingSubmitted>(_onSubmitted);
  }

  final AppointmentBookingRepository appointmentBookingRepository;

  Future<void> _onSubmitted(
    AppointmentBookingSubmitted event,
    Emitter<AppointmentBookingState> emit,
  ) async {
    if (isClosed || state is AppointmentBookingLoading) return;
    emit(const AppointmentBookingLoading());
    final result = await appointmentBookingRepository.submit(event.request);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(AppointmentBookingFailure(failure)),
      (data) => emit(AppointmentBookingSuccessful(data, event.request.day)),
    );
  }
}
