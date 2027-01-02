import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../account/domain/entities/account_overview.dart';
import '../../../../applications/domain/entities/application.dart';
import '../../../domain/entities/appointment.dart';
import '../../../domain/repositories/appointment_booking_repository.dart';

part 'appointment_booking_options_event.dart';
part 'appointment_booking_options_state.dart';

@injectable
class AppointmentBookingOptionsBloc
    extends
        Bloc<AppointmentBookingOptionsEvent, AppointmentBookingOptionsState> {
  AppointmentBookingOptionsBloc({required this.appointmentBookingRepository})
    : super(const AppointmentBookingOptionsInitial()) {
    on<AppointmentBookingOptionsFetchRequested>(_onFetchRequested);
  }

  final AppointmentBookingRepository appointmentBookingRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    AppointmentBookingOptionsFetchRequested event,
    Emitter<AppointmentBookingOptionsState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(AppointmentBookingOptionsLoading(state.data));
    if (event.direct) {
      final profile = await appointmentBookingRepository.client();
      if (isClosed || emit.isDone || revision != _requestRevision) return;
      profile.fold(
        (failure) => emit(AppointmentBookingOptionsFailure(failure)),
        (client) => emit(AppointmentBookingDirectReady(client)),
      );
      return;
    }
    final result = await appointmentBookingRepository.options(
      original: event.original,
    );
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(AppointmentBookingOptionsFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty
            ? const AppointmentBookingOptionsEmpty()
            : AppointmentBookingOptionsSuccessful(data),
      ),
    );
  }
}
