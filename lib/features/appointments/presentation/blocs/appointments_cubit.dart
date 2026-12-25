import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dartz/dartz.dart' show Either, Left;
import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../data/services/appointments_clock.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/appointments_repository.dart';

class AppointmentsState {
  const AppointmentsState({
    required this.month,
    required this.selectedDay,
    required this.today,
    required this.nowUtc,
    this.calendar = const RequestState(),
    this.day = const RequestState(),
    this.list = const RequestState(),
  });
  final DateTime month, selectedDay, today, nowUtc;
  final RequestState<AppointmentMonth> calendar;
  final RequestState<List<Appointment>> day, list;
  AppointmentsState copyWith({
    DateTime? month,
    DateTime? selectedDay,
    DateTime? today,
    DateTime? nowUtc,
    RequestState<AppointmentMonth>? calendar,
    RequestState<List<Appointment>>? day,
    RequestState<List<Appointment>>? list,
  }) => AppointmentsState(
    month: month ?? this.month,
    selectedDay: selectedDay ?? this.selectedDay,
    today: today ?? this.today,
    nowUtc: nowUtc ?? this.nowUtc,
    calendar: calendar ?? this.calendar,
    day: day ?? this.day,
    list: list ?? this.list,
  );
}

@injectable
class AppointmentsCubit extends Cubit<AppointmentsState> {
  AppointmentsCubit(this._repository, this._clock)
    : super(_initial(_clock.now()));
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

  final AppointmentsRepository _repository;
  final AppointmentsClock _clock;
  bool _authenticated = false;
  int _monthRequest = 0,
      _dayRequest = 0,
      _selectionRevision = 0,
      _listRequest = 0;
  Future<void> initialize({required bool authenticated}) async {
    _authenticated = authenticated;
    await _loadMonth(state.month, state.selectedDay, chooseUpcoming: true);
  }

  void updateToday() {
    if (isClosed) return;
    final now = _clock.now();
    emit(state.copyWith(today: _officeDay(now), nowUtc: now.toUtc()));
  }

  Future<Either<Failure, Appointment>> details(Appointment event) async {
    if (!_authenticated || isClosed) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    return _repository.getDetails(event);
  }

  bool _discardIfDenied(Failure? failure) {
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
        calendar: RequestState(status: RequestStatus.failure, failure: failure),
        day: const RequestState(),
        list: RequestState(status: RequestStatus.failure, failure: failure),
      ),
    );
    return true;
  }

  Future<void> loadList({bool refresh = false}) async {
    if (isClosed ||
        state.list.status == RequestStatus.loading ||
        (!refresh && state.list.status == RequestStatus.success)) {
      return;
    }
    final request = ++_listRequest;
    if (!_authenticated) {
      emit(
        state.copyWith(
          list: const RequestState(status: RequestStatus.success, data: []),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        list: RequestState(
          status: RequestStatus.loading,
          data: state.list.data,
        ),
      ),
    );
    if (refresh) updateToday();
    final result = await _repository.getList(refresh: refresh);
    if (isClosed || request != _listRequest) return;
    if (_discardIfDenied(result.fold((failure) => failure, (_) => null))) {
      return;
    }
    result.fold(
      (failure) => emit(
        state.copyWith(
          list: RequestState(
            status: RequestStatus.failure,
            data: state.list.data,
            failure: failure,
          ),
        ),
      ),
      (items) => emit(
        state.copyWith(
          list: RequestState(
            status: RequestStatus.success,
            data: List.unmodifiable(items),
          ),
        ),
      ),
    );
    if (result.isRight() &&
        (refresh || state.calendar.status == RequestStatus.failure)) {
      await _loadMonth(state.month, state.selectedDay);
    }
  }

  Future<void> refresh() {
    updateToday();
    return _loadMonth(state.month, state.selectedDay, refresh: true);
  }

  Future<void> showRequestedDay(DateTime day) async {
    if (isClosed || !_authenticated) return;
    updateToday();
    _selectionRevision++;
    await _loadMonth(
      AppointmentDates.month(day),
      AppointmentDates.day(day),
      refresh: true,
    );
  }

  Future<void> moveMonth(int delta) async {
    final month = DateTime.utc(state.month.year, state.month.month + delta);
    if (month.year < 1 || month.year > 9999) return;
    _selectionRevision++;
    final last = AppointmentDates.daysInMonth(month);
    await _loadMonth(
      month,
      DateTime.utc(
        month.year,
        month.month,
        state.selectedDay.day.clamp(1, last),
      ),
    );
  }

  Future<void> _loadMonth(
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
        calendar: RequestState(
          status: RequestStatus.loading,
          data: same ? state.calendar.data : null,
        ),
        day: sameDay ? state.day : const RequestState(),
      ),
    );
    if (!_authenticated) {
      emit(
        state.copyWith(
          calendar: RequestState(
            status: RequestStatus.success,
            data: AppointmentMonth(month: month, days: {}),
          ),
          day: const RequestState(status: RequestStatus.success, data: []),
        ),
      );
      return;
    }
    final result = await _repository.getMonth(month, refresh: refresh);
    if (isClosed || request != _monthRequest) return;
    AppointmentMonth? calendar;
    Failure? failure;
    result.fold((error) => failure = error, (value) => calendar = value);
    if (failure != null) {
      if (_discardIfDenied(failure)) return;
      emit(
        state.copyWith(
          calendar: RequestState(
            status: RequestStatus.failure,
            data: state.calendar.data,
            failure: failure,
          ),
          day:
              state.day.status == RequestStatus.loading &&
                  state.day.data == null
              ? RequestState(status: RequestStatus.failure, failure: failure)
              : state.day,
        ),
      );
      return;
    }
    var day = state.selectedDay;
    if (chooseUpcoming &&
        selection == _selectionRevision &&
        AppointmentDates.sameMonth(month, state.today)) {
      final candidates =
          calendar!.days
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
        state.list.status != RequestStatus.initial &&
        state.list.status != RequestStatus.loading;
    emit(
      state.copyWith(
        selectedDay: day,
        calendar: RequestState(status: RequestStatus.success, data: calendar),
        list: reloadList ? const RequestState() : state.list,
      ),
    );
    await Future.wait([
      if (reloadList) loadList(),
      if (selection == _selectionRevision)
        _loadDay(
          day,
          retainData: same && AppointmentDates.sameDay(day, selected),
        ),
    ]);
  }

  Future<void> selectDay(DateTime day) async {
    if (isClosed || !AppointmentDates.sameMonth(day, state.month)) return;
    if (AppointmentDates.sameDay(day, state.selectedDay) &&
        state.day.status == RequestStatus.success) {
      return;
    }
    _selectionRevision++;
    emit(
      state.copyWith(
        selectedDay: AppointmentDates.day(day),
        day: const RequestState(),
      ),
    );
    await _loadDay(AppointmentDates.day(day));
  }

  Future<void> retryDay() => _loadDay(state.selectedDay);
  Future<void> _loadDay(DateTime day, {bool retainData = false}) async {
    if (isClosed) return;
    final request = ++_dayRequest;
    if (!_authenticated) {
      emit(
        state.copyWith(
          day: const RequestState(status: RequestStatus.success, data: []),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        day: RequestState(
          status: RequestStatus.loading,
          data: retainData ? state.day.data : null,
        ),
      ),
    );
    final result = await _repository.getDay(day);
    if (isClosed || request != _dayRequest) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          day: RequestState(
            status: RequestStatus.failure,
            data: state.day.data,
            failure: failure,
          ),
        ),
      ),
      (items) {
        final sorted = [...items]
          ..sort((a, b) => a.startsAtUtc.compareTo(b.startsAtUtc));
        emit(
          state.copyWith(
            day: RequestState(
              status: RequestStatus.success,
              data: List.unmodifiable(sorted),
            ),
          ),
        );
      },
    );
  }
}
