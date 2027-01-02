part of 'appointments_bloc.dart';

class AppointmentsState {
  const AppointmentsState({
    required this.month,
    required this.selectedDay,
    required this.today,
    required this.nowUtc,
    this.calendar = const AppointmentInitial(),
    this.day = const AppointmentInitial(),
    this.list = const AppointmentInitial(),
  });
  final DateTime month, selectedDay, today, nowUtc;
  final AppointmentSection<AppointmentMonth> calendar;
  final AppointmentSection<List<Appointment>> day, list;
  AppointmentsState copyWith({
    DateTime? month,
    DateTime? selectedDay,
    DateTime? today,
    DateTime? nowUtc,
    AppointmentSection<AppointmentMonth>? calendar,
    AppointmentSection<List<Appointment>>? day,
    AppointmentSection<List<Appointment>>? list,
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

/// Each calendar section can refresh or fail independently.
sealed class AppointmentSection<T> {
  const AppointmentSection({this.data});
  final T? data;
  Failure? get failure => null;
}

final class AppointmentInitial<T> extends AppointmentSection<T> {
  const AppointmentInitial();
}

final class AppointmentLoading<T> extends AppointmentSection<T> {
  const AppointmentLoading({super.data});
}

final class AppointmentSuccessful<T> extends AppointmentSection<T> {
  const AppointmentSuccessful({required T super.data});
}

final class AppointmentFailure<T> extends AppointmentSection<T> {
  const AppointmentFailure({required this.failure, super.data});
  @override
  final Failure failure;
}
