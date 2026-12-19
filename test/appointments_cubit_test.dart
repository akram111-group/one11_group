import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/request/request_cubit.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/presentation/blocs/appointments_cubit.dart';
import '../integration_test/fixtures/appointments_fixture.dart';

void main() {
  const failure = ServerFailure(errorCode: ServerErrorCode.timeout);
  test(
    'Reference month selects the upcoming appointment and retains office time',
    () async {
      final repo = AppointmentsFixture();
      final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
      addTearDown(cubit.close);
      await cubit.initialize(authenticated: true);
      expect(cubit.state.month, DateTime.utc(2026, 10));
      expect(cubit.state.today.day, 29);
      expect(cubit.state.selectedDay.day, 30);
      expect(cubit.state.calendar.data!.days, {12, 30});
      expect(cubit.state.day.data!.single.displayStart.hour, 11);
    },
  );
  test(
    'Guest calendar navigation never requests private appointment data',
    () async {
      final repo = AppointmentsFixture();
      final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
      addTearDown(cubit.close);
      await cubit.initialize(authenticated: false);
      await cubit.moveMonth(1);
      await cubit.selectDay(DateTime.utc(2026, 11, 15));
      await cubit.refresh();
      expect(repo.monthCalls, 0);
      expect(repo.dayCalls, 0);
      expect(cubit.state.calendar.data!.days, isEmpty);
      expect(cubit.state.day.data, isEmpty);
    },
  );
  test('Month navigation handles leap years and year boundaries', () async {
    final clock = AppointmentsFixtureClock()..date = DateTime(2028, 1, 31);
    final cubit = AppointmentsCubit(AppointmentsFixture(), clock);
    addTearDown(cubit.close);
    await cubit.initialize(authenticated: true);
    await cubit.moveMonth(1);
    expect(cubit.state.selectedDay, DateTime.utc(2028, 2, 29));
    await cubit.moveMonth(-25);
    expect(cubit.state.month, DateTime.utc(2026, 1));
    await cubit.selectDay(DateTime.utc(2026, 1, 31));
    await cubit.moveMonth(1);
    expect(cubit.state.selectedDay, DateTime.utc(2026, 2, 28));
    await cubit.moveMonth(-2);
    expect(cubit.state.month, DateTime.utc(2025, 12));
    await cubit.moveMonth(1);
    expect(cubit.state.month, DateTime.utc(2026, 1));
  });
  test('Older month response cannot overwrite a later month', () async {
    final pending = Completer<Either<Failure, AppointmentMonth>>();
    final repo = AppointmentsFixture();
    repo.monthHandler = (month) async => month.month == 10
        ? await pending.future
        : Right(AppointmentMonth(month: month, days: {}));
    final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
    addTearDown(cubit.close);
    final initial = cubit.initialize(authenticated: true);
    await cubit.moveMonth(1);
    pending.complete(Right(repo.content.month(DateTime.utc(2026, 10))));
    await initial;
    expect(cubit.state.month, DateTime.utc(2026, 11));
    expect(cubit.state.calendar.data!.month, DateTime.utc(2026, 11));
    expect(cubit.state.day.data, isEmpty);
  });
  test(
    'Older day response cannot appear under a newly selected date',
    () async {
      final repo = AppointmentsFixture();
      final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
      addTearDown(cubit.close);
      await cubit.initialize(authenticated: true);
      final pending = Completer<Either<Failure, List<Appointment>>>();
      repo.dayHandler = (day) async =>
          day.day == 12 ? await pending.future : const Right([]);
      final old = cubit.selectDay(DateTime.utc(2026, 10, 12));
      await cubit.selectDay(DateTime.utc(2026, 10, 13));
      pending.complete(Right([repo.content.wealthReview]));
      await old;
      expect(cubit.state.selectedDay.day, 13);
      expect(cubit.state.day.data, isEmpty);
    },
  );
  test('User date selection during month loading takes precedence', () async {
    final repo = AppointmentsFixture();
    final pending = Completer<Either<Failure, AppointmentMonth>>();
    repo.monthHandler = (_) => pending.future;
    final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
    addTearDown(cubit.close);
    final initial = cubit.initialize(authenticated: true);
    await cubit.selectDay(DateTime.utc(2026, 10, 15));
    pending.complete(Right(repo.content.month(DateTime.utc(2026, 10))));
    await initial;
    expect(cubit.state.selectedDay.day, 15);
    expect(cubit.state.day.data, isEmpty);
    expect(repo.dayCalls, 1);
  });
  test(
    'Refresh failure retains loaded data and retry restores successful state',
    () async {
      final repo = AppointmentsFixture();
      final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
      addTearDown(cubit.close);
      await cubit.initialize(authenticated: true);
      repo.monthFailure = failure;
      await cubit.refresh();
      expect(cubit.state.calendar.status, RequestStatus.failure);
      expect(cubit.state.calendar.data!.days, contains(30));
      expect(cubit.state.day.data!.single.id, 'design-wealth-review');
      repo.monthFailure = null;
      repo.dayFailure = failure;
      await cubit.refresh();
      expect(cubit.state.day.status, RequestStatus.failure);
      expect(cubit.state.day.data, isNotEmpty);
      repo.dayFailure = null;
      await cubit.retryDay();
      expect(cubit.state.day.status, RequestStatus.success);
    },
  );
  test(
    'Failed refresh does not leave an invalidated day request spinning',
    () async {
      final repo = AppointmentsFixture();
      final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
      addTearDown(cubit.close);
      await cubit.initialize(authenticated: true);
      final pending = Completer<Either<Failure, List<Appointment>>>();
      repo.dayHandler = (_) => pending.future;
      final old = cubit.selectDay(DateTime.utc(2026, 10, 12));
      repo.monthFailure = failure;
      await cubit.refresh();
      expect(cubit.state.day.status, RequestStatus.failure);
      pending.complete(const Right([]));
      await old;
      expect(cubit.state.day.status, RequestStatus.failure);
    },
  );
  test('Closed calendar ignores late responses', () async {
    final repo = AppointmentsFixture();
    final pending = Completer<Either<Failure, AppointmentMonth>>();
    repo.monthHandler = (_) => pending.future;
    final cubit = AppointmentsCubit(repo, AppointmentsFixtureClock());
    final initial = cubit.initialize(authenticated: true);
    await cubit.close();
    pending.complete(Right(repo.content.month(DateTime.utc(2026, 10))));
    await initial;
    expect(repo.dayCalls, 0);
  });
  test('Today updates without changing selected month or day', () async {
    final clock = AppointmentsFixtureClock();
    final cubit = AppointmentsCubit(AppointmentsFixture(), clock);
    addTearDown(cubit.close);
    await cubit.initialize(authenticated: true);
    clock.date = DateTime(2026, 11, 1);
    cubit.updateToday();
    expect(cubit.state.today, DateTime.utc(2026, 11, 1));
    expect(cubit.state.month, DateTime.utc(2026, 10));
    expect(cubit.state.selectedDay.day, 30);
  });
  test('Office offset determines the calendar date across midnight', () {
    Appointment item(int offset) => Appointment(
      id: 'offset',
      title: 'Test',
      arabicTitle: 'اختبار',
      startsAtUtc: DateTime.utc(2026, 10, 29, 23),
      utcOffsetMinutes: offset,
      format: AppointmentFormat.videoCall,
      advisor: 'Test',
      arabicAdvisor: 'اختبار',
    );
    expect(
      AppointmentDates.day(item(240).displayStart),
      DateTime.utc(2026, 10, 30),
    );
    expect(item(240).displayStart.hour, 3);
    expect(
      AppointmentDates.day(item(-300).displayStart),
      DateTime.utc(2026, 10, 29),
    );
    expect(item(-300).displayStart.hour, 18);
  });
}
