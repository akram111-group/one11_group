import 'package:dartz/dartz.dart' show Either, Left;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../data/services/appointments_clock.dart';
import '../../../domain/entities/appointment.dart';
import '../../../domain/repositories/appointments_repository.dart';

part 'appointments_event.dart';
part 'appointments_state.dart';

@injectable
class AppointmentsBloc extends Bloc<AppointmentsEvent, AppointmentsState> {
  AppointmentsBloc({required this.appointmentsRepository, required this.clock})
    : super(_initial(clock.now())) {
    on<AppointmentsStarted>(_onStarted);
    on<AppointmentsTodayUpdated>(_onTodayUpdated);
    on<AppointmentsListRequested>(_onListRequested);
    on<AppointmentsRefreshRequested>(_onRefreshRequested);
    on<AppointmentsDayRequested>(_onDayRequested);
    on<AppointmentsMonthChanged>(_onMonthChanged);
    on<AppointmentsDaySelected>(_onDaySelected);
    on<AppointmentsDayRetryRequested>(_onDayRetryRequested);
  }

  static DateTime _officeDay(DateTime now) =>
      AppointmentDates.day(now.toUtc().add(AppointmentDates.officeOffset));
  static AppointmentsState _initial(DateTime now) {
    final today = _officeDay(now);
    return AppointmentsState(
      month: AppointmentDates.month(today),
      selectedDay: today,
      today: today,
      nowUtc: now.toUtc(),
    );
  }

  final AppointmentsRepository appointmentsRepository;
  final AppointmentsClock clock;
  bool _authenticated = false;
  int _monthRequest = 0,
      _dayRequest = 0,
      _selectionRevision = 0,
      _listRequest = 0;

  Future<void> _onStarted(
    AppointmentsStarted event,
    Emitter<AppointmentsState> emit,
  ) async {
    final authenticated = event.authenticated;

    _authenticated = authenticated;
    await _loadMonth(
      emit,
      state.month,
      state.selectedDay,
      chooseUpcoming: true,
    );
  }

  void _onTodayUpdated(
    AppointmentsTodayUpdated event,
    Emitter<AppointmentsState> emit,
  ) {
    if (isClosed) return;
    final now = clock.now();
    emit(state.copyWith(today: _officeDay(now), nowUtc: now.toUtc()));
  }

  Future<Either<Failure, Appointment>> details(Appointment event) async {
    if (!_authenticated || isClosed) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    return appointmentsRepository.getDetails(event);
  }

  bool _discardIfDenied(Emitter<AppointmentsState> emit, Failure? failure) {
    if (failure is! ServerFailure ||
        (failure.errorCode != ServerErrorCode.forbidden &&
            failure.errorCode != ServerErrorCode.unauthenticated)) {
      return false;
    }
    ++_monthRequest;
    ++_dayRequest;
    ++_listRequest;
    emit(
      state.copyWith(
        calendar: AppointmentFailure(failure: failure),
        day: const AppointmentInitial(),
        list: AppointmentFailure(failure: failure),
      ),
    );
    return true;
  }

  Future<void> _onListRequested(
    AppointmentsListRequested event,
    Emitter<AppointmentsState> emit,
  ) async {
    final refresh = event.refresh;

    if (isClosed ||
        state.list is AppointmentLoading ||
        (!refresh && state.list is AppointmentSuccessful)) {
      return;
    }
    final request = ++_listRequest;
    if (!_authenticated) {
      emit(state.copyWith(list: const AppointmentSuccessful(data: [])));
      return;
    }
    emit(state.copyWith(list: AppointmentLoading(data: state.list.data)));
    if (refresh) _onTodayUpdated(AppointmentsTodayUpdated(), emit);
    final result = await appointmentsRepository.getList(refresh: refresh);
    if (isClosed || request != _listRequest) return;
    if (_discardIfDenied(
      emit,
      result.fold((failure) => failure, (_) => null),
    )) {
      return;
    }
    result.fold(
      (failure) => emit(
        state.copyWith(
          list: AppointmentFailure(data: state.list.data, failure: failure),
        ),
      ),
      (items) => emit(
        state.copyWith(
          list: AppointmentSuccessful(data: List.unmodifiable(items)),
        ),
      ),
    );
    if (result.isRight() && (refresh || state.calendar is AppointmentFailure)) {
      await _loadMonth(emit, state.month, state.selectedDay);
    }
  }

  Future<void> _onRefreshRequested(
    AppointmentsRefreshRequested event,
    Emitter<AppointmentsState> emit,
  ) {
    _onTodayUpdated(AppointmentsTodayUpdated(), emit);
    return _loadMonth(emit, state.month, state.selectedDay, refresh: true);
  }

  Future<void> _onDayRequested(
    AppointmentsDayRequested event,
    Emitter<AppointmentsState> emit,
  ) async {
    final day = event.day;

    if (isClosed || !_authenticated) return;
    _onTodayUpdated(AppointmentsTodayUpdated(), emit);
    _selectionRevision++;
    await _loadMonth(
      emit,
      AppointmentDates.month(day),
      AppointmentDates.day(day),
      refresh: true,
    );
  }

  Future<void> _onMonthChanged(
    AppointmentsMonthChanged event,
    Emitter<AppointmentsState> emit,
  ) async {
    final delta = event.delta;

    final month = DateTime.utc(state.month.year, state.month.month + delta);
    if (month.year < 1 || month.year > 9999) return;
    _selectionRevision++;
    final last = AppointmentDates.daysInMonth(month);
    await _loadMonth(
      emit,
      month,
      DateTime.utc(
        month.year,
        month.month,
        state.selectedDay.day.clamp(1, last),
      ),
    );
  }

  Future<void> _loadMonth(
    Emitter<AppointmentsState> emit,
    DateTime month,
    DateTime selected, {
    bool chooseUpcoming = false,
    bool refresh = false,
  }) async {
    if (isClosed) return;
    final request = ++_monthRequest, selection = _selectionRevision;
    ++_dayRequest;
    final same = AppointmentDates.sameMonth(month, state.month);
    final sameDay = AppointmentDates.sameDay(selected, state.selectedDay);
    emit(
      state.copyWith(
        month: month,
        selectedDay: selected,
        calendar: AppointmentLoading(data: same ? state.calendar.data : null),
        day: sameDay ? state.day : const AppointmentInitial(),
      ),
    );
    if (!_authenticated) {
      emit(
        state.copyWith(
          calendar: AppointmentSuccessful(
            data: AppointmentMonth(month: month, days: {}),
          ),
          day: const AppointmentSuccessful(data: []),
        ),
      );
      return;
    }
    final result = await appointmentsRepository.getMonth(
      month,
      refresh: refresh,
    );
    if (isClosed || request != _monthRequest) return;
    final failure = result.fold<Failure?>((failure) => failure, (_) => null);
    if (failure != null) {
      if (_discardIfDenied(emit, failure)) return;
      emit(
        state.copyWith(
          calendar: AppointmentFailure(
            data: state.calendar.data,
            failure: failure,
          ),
          day: state.day is AppointmentLoading && state.day.data == null
              ? AppointmentFailure(failure: failure)
              : state.day,
        ),
      );
      return;
    }
    final calendar = result.toOption().toNullable()!;
    var day = state.selectedDay;
    if (chooseUpcoming &&
        selection == _selectionRevision &&
        AppointmentDates.sameMonth(month, state.today)) {
      final candidates =
          calendar.days
              .where(
                (value) =>
                    value >= state.today.day &&
                    value <= AppointmentDates.daysInMonth(month),
              )
              .toList()
            ..sort();
      if (candidates.isNotEmpty) {
        day = DateTime.utc(month.year, month.month, candidates.first);
      }
    }
    final reloadList =
        refresh &&
        state.list is! AppointmentInitial &&
        state.list is! AppointmentLoading;
    emit(
      state.copyWith(
        selectedDay: day,
        calendar: AppointmentSuccessful(data: calendar),
        list: reloadList ? const AppointmentInitial() : state.list,
      ),
    );
    await Future.wait([
      if (reloadList) _onListRequested(AppointmentsListRequested(), emit),
      if (selection == _selectionRevision)
        _loadDay(
          emit,
          day,
          retainData: same && AppointmentDates.sameDay(day, selected),
        ),
    ]);
  }

  Future<void> _onDaySelected(
    AppointmentsDaySelected event,
    Emitter<AppointmentsState> emit,
  ) async {
    final day = event.day;

    if (isClosed || !AppointmentDates.sameMonth(day, state.month)) return;
    if (AppointmentDates.sameDay(day, state.selectedDay) &&
        state.day is AppointmentSuccessful) {
      return;
    }
    _selectionRevision++;
    emit(
      state.copyWith(
        selectedDay: AppointmentDates.day(day),
        day: const AppointmentInitial(),
      ),
    );
    await _loadDay(emit, AppointmentDates.day(day));
  }

  Future<void> _onDayRetryRequested(
    AppointmentsDayRetryRequested event,
    Emitter<AppointmentsState> emit,
  ) async {
    await _loadDay(emit, state.selectedDay);
  }

  Future<void> _loadDay(
    Emitter<AppointmentsState> emit,
    DateTime day, {
    bool retainData = false,
  }) async {
    if (isClosed) return;
    final request = ++_dayRequest;
    if (!_authenticated) {
      emit(state.copyWith(day: const AppointmentSuccessful(data: [])));
      return;
    }
    emit(
      state.copyWith(
        day: AppointmentLoading(data: retainData ? state.day.data : null),
      ),
    );
    final result = await appointmentsRepository.getDay(day);
    if (isClosed || request != _dayRequest) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          day: AppointmentFailure(data: state.day.data, failure: failure),
        ),
      ),
      (items) {
        final sorted = [...items]
          ..sort((a, b) => a.startsAtUtc.compareTo(b.startsAtUtc));
        emit(
          state.copyWith(
            day: AppointmentSuccessful(data: List.unmodifiable(sorted)),
          ),
        );
      },
    );
  }
}
