import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../../applications/data/repositories/application_files.dart';
import '../../../data/repositories/appointment_schedule_repository.dart';
import '../../../domain/entities/appointment_schedule.dart';
part 'appointment_schedule_event.dart';
part 'appointment_schedule_state.dart';

@injectable
class AppointmentScheduleBloc
    extends Bloc<AppointmentScheduleEvent, AppointmentScheduleState> {
  AppointmentScheduleBloc({required this.repository})
    : super(const ScheduleInitial()) {
    on<ScheduleFetchRequested>(_onFetchRequested);
    on<ScheduleServicesRequested>(_onServicesRequested);
    on<ScheduleSubmitRequested>(_onSubmitRequested);
  }
  final AppointmentScheduleRepository repository;
  Future<void> _onFetchRequested(
    ScheduleFetchRequested event,
    Emitter<AppointmentScheduleState> emit,
  ) async {
    if (state is! ScheduleInitial && state is! ScheduleLoadFailure) return;
    emit(const ScheduleLoading());
    final result = await repository.load();
    if (emit.isDone) return;
    result.fold(
      (failure) => emit(ScheduleLoadFailure(failure)),
      (options) => emit(ScheduleReady(options)),
    );
  }

  Future<void> _onServicesRequested(
    ScheduleServicesRequested event,
    Emitter<AppointmentScheduleState> emit,
  ) async {
    final ready = state;
    if (ready is! ScheduleReady ||
        ready.loadingServices ||
        ready.options.services.isNotEmpty) {
      return;
    }
    emit(ScheduleReady(ready.options, loadingServices: true));
    final result = await repository.loadServices();
    if (emit.isDone || isClosed) return;
    result.fold(
      (failure) => emit(ScheduleReady(ready.options, servicesFailure: failure)),
      (options) => emit(ScheduleReady(options)),
    );
  }

  Future<void> _onSubmitRequested(
    ScheduleSubmitRequested event,
    Emitter<AppointmentScheduleState> emit,
  ) async {
    final ready = state;
    if (ready is! ScheduleReady) return;
    emit(ScheduleSending(ready.options));
    final result = await repository.submit(event.request, event.document);
    if (emit.isDone) return;
    result.fold(
      (failure) {
        if (repository.sent) {
          emit(ScheduleUncertain(event.request.officeTime));
        } else {
          emit(ScheduleReady(ready.options, failure: failure));
        }
      },
      (reference) =>
          emit(ScheduleSubmitted(reference, event.request.officeTime)),
    );
  }
}
