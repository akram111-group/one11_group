import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/entities/appointment.dart';
import '../../../domain/repositories/appointments_repository.dart';
import '../appointments/appointments_bloc.dart';

part 'appointment_details_event.dart';
part 'appointment_details_state.dart';

@injectable
class AppointmentDetailsBloc
    extends Bloc<AppointmentDetailsEvent, AppointmentDetailsState> {
  AppointmentDetailsBloc({
    required this.appointmentsRepository,
    required this.auth,
  }) : super(const AppointmentDetailsInitial()) {
    on<AppointmentDetailsFetchRequested>(_onFetchRequested);
  }

  final AppointmentsRepository appointmentsRepository;
  final AuthBloc auth;
  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    AppointmentDetailsFetchRequested event,
    Emitter<AppointmentDetailsState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(AppointmentDetailsLoading(state.data));
    final result = await _resolve(event);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(AppointmentDetailsFailure(failure, state.data)),
      (data) => emit(AppointmentDetailsSuccessful(data)),
    );
  }

  Future<Either<Failure, Appointment>> _resolve(
    AppointmentDetailsFetchRequested event,
  ) async {
    bool authorized() =>
        !isClosed &&
        auth.revision == event.revision &&
        auth.state == AuthStatus.authenticated;
    if (!authorized()) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    if (event.calendar != null && event.appointment != null) {
      return event.calendar!.details(event.appointment!);
    }
    final events = await appointmentsRepository.getList(refresh: true);
    return events.fold<Future<Either<Failure, Appointment>>>(
      (failure) async => Left(failure),
      (items) async {
        final appointment = items
            .where((item) => item.id == event.id)
            .firstOrNull;
        if (appointment == null || !authorized()) {
          return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
        }
        return appointmentsRepository.getDetails(appointment);
      },
    );
  }
}
