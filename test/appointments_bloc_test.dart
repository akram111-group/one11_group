import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/presentation/blocs/appointments/appointments_bloc.dart';
import '../integration_test/fixtures/appointments_fixture.dart';

void main() {
  const failure = ServerFailure(errorCode: ServerErrorCode.timeout);
  test(
    'Reference month selects the upcoming appointment and retains office time',
    () async {
      final repo = AppointmentsFixture();
      final bloc = AppointmentsBloc(
        appointmentsRepository: repo,
        clock: AppointmentsFixtureClock(),
      );
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: true));
      await pumpEventQueue();
      expect(bloc.state.month, DateTime.utc(2026, 10));
      expect(bloc.state.today.day, 29);
      expect(bloc.state.selectedDay.day, 30);
      expect(bloc.state.calendar.data!.days, {12, 30});
      expect(bloc.state.day.data!.single.displayStart.hour, 11);
    },
  );
  test(
    'Guest calendar navigation never requests private appointment data',
    () async {
      final repo = AppointmentsFixture();
      final bloc = AppointmentsBloc(
        appointmentsRepository: repo,
        clock: AppointmentsFixtureClock(),
      );
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: false));
      await pumpEventQueue();
      bloc.add(AppointmentsMonthChanged(1));
      await pumpEventQueue();
      bloc.add(AppointmentsDaySelected(DateTime.utc(2026, 11, 15)));
      await pumpEventQueue();
      bloc.add(AppointmentsRefreshRequested());
      await pumpEventQueue();
      expect(repo.monthCalls, 0);
      expect(repo.dayCalls, 0);
      expect(bloc.state.calendar.data!.days, isEmpty);
      expect(bloc.state.day.data, isEmpty);
    },
  );
  test('Month navigation handles leap years and year boundaries', () async {
    final clock = AppointmentsFixtureClock()..date = DateTime(2028, 1, 31);
    final bloc = AppointmentsBloc(
      appointmentsRepository: AppointmentsFixture(),
      clock: clock,
    );
    addTearDown(bloc.close);
    bloc.add(AppointmentsStarted(authenticated: true));
    await pumpEventQueue();
    bloc.add(AppointmentsMonthChanged(1));
    await pumpEventQueue();
    expect(bloc.state.selectedDay, DateTime.utc(2028, 2, 29));
    bloc.add(AppointmentsMonthChanged(-25));
    await pumpEventQueue();
    expect(bloc.state.month, DateTime.utc(2026, 1));
    bloc.add(AppointmentsDaySelected(DateTime.utc(2026, 1, 31)));
    await pumpEventQueue();
    bloc.add(AppointmentsMonthChanged(1));
    await pumpEventQueue();
    expect(bloc.state.selectedDay, DateTime.utc(2026, 2, 28));
    bloc.add(AppointmentsMonthChanged(-2));
    await pumpEventQueue();
    expect(bloc.state.month, DateTime.utc(2025, 12));
    bloc.add(AppointmentsMonthChanged(1));
    await pumpEventQueue();
    expect(bloc.state.month, DateTime.utc(2026, 1));
  });
  test('Older month response cannot overwrite a later month', () async {
    final pending = Completer<Either<Failure, AppointmentMonth>>();
    final repo = AppointmentsFixture();
    repo.monthHandler = (month) async => month.month == 10
        ? await pending.future
        : Right(AppointmentMonth(month: month, days: {}));
    final bloc = AppointmentsBloc(
      appointmentsRepository: repo,
      clock: AppointmentsFixtureClock(),
    );
    addTearDown(bloc.close);
    bloc.add(AppointmentsStarted(authenticated: true));
    bloc.add(AppointmentsMonthChanged(1));
    await pumpEventQueue();
    pending.complete(Right(repo.content.month(DateTime.utc(2026, 10))));
    await pumpEventQueue();
    expect(bloc.state.month, DateTime.utc(2026, 11));
    expect(bloc.state.calendar.data!.month, DateTime.utc(2026, 11));
    expect(bloc.state.day.data, isEmpty);
  });
  test(
    'Older day response cannot appear under a newly selected date',
    () async {
      final repo = AppointmentsFixture();
      final bloc = AppointmentsBloc(
        appointmentsRepository: repo,
        clock: AppointmentsFixtureClock(),
      );
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: true));
      await pumpEventQueue();
      final pending = Completer<Either<Failure, List<Appointment>>>();
      repo.dayHandler = (day) async =>
          day.day == 12 ? await pending.future : const Right([]);
      bloc.add(AppointmentsDaySelected(DateTime.utc(2026, 10, 12)));
      bloc.add(AppointmentsDaySelected(DateTime.utc(2026, 10, 13)));
      await pumpEventQueue();
      pending.complete(Right([repo.content.wealthReview]));
      await pumpEventQueue();
      expect(bloc.state.selectedDay.day, 13);
      expect(bloc.state.day.data, isEmpty);
    },
  );
  test('User date selection during month loading takes precedence', () async {
    final repo = AppointmentsFixture();
    final pending = Completer<Either<Failure, AppointmentMonth>>();
    repo.monthHandler = (_) => pending.future;
    final bloc = AppointmentsBloc(
      appointmentsRepository: repo,
      clock: AppointmentsFixtureClock(),
    );
    addTearDown(bloc.close);
    bloc.add(AppointmentsStarted(authenticated: true));
    bloc.add(AppointmentsDaySelected(DateTime.utc(2026, 10, 15)));
    await pumpEventQueue();
    pending.complete(Right(repo.content.month(DateTime.utc(2026, 10))));
    await pumpEventQueue();
    expect(bloc.state.selectedDay.day, 15);
    expect(bloc.state.day.data, isEmpty);
    expect(repo.dayCalls, 1);
  });
  test(
    'Refresh failure retains loaded data and retry restores successful state',
    () async {
      final repo = AppointmentsFixture();
      final bloc = AppointmentsBloc(
        appointmentsRepository: repo,
        clock: AppointmentsFixtureClock(),
      );
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: true));
      await pumpEventQueue();
      repo.monthFailure = failure;
      bloc.add(AppointmentsRefreshRequested());
      await pumpEventQueue();
      expect(bloc.state.calendar, isA<AppointmentFailure>());
      expect(bloc.state.calendar.data!.days, contains(30));
      expect(bloc.state.day.data!.single.id, 'design-wealth-review');
      repo.monthFailure = null;
      repo.dayFailure = failure;
      bloc.add(AppointmentsRefreshRequested());
      await pumpEventQueue();
      expect(bloc.state.day, isA<AppointmentFailure>());
      expect(bloc.state.day.data, isNotEmpty);
      repo.dayFailure = null;
      bloc.add(AppointmentsDayRetryRequested());
      await pumpEventQueue();
      expect(bloc.state.day, isA<AppointmentSuccessful>());
    },
  );
  test(
    'Failed refresh does not leave an invalidated day request spinning',
    () async {
      final repo = AppointmentsFixture();
      final bloc = AppointmentsBloc(
        appointmentsRepository: repo,
        clock: AppointmentsFixtureClock(),
      );
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: true));
      await pumpEventQueue();
      final pending = Completer<Either<Failure, List<Appointment>>>();
      repo.dayHandler = (_) => pending.future;
      bloc.add(AppointmentsDaySelected(DateTime.utc(2026, 10, 12)));
      repo.monthFailure = failure;
      bloc.add(AppointmentsRefreshRequested());
      await pumpEventQueue();
      expect(bloc.state.day, isA<AppointmentFailure>());
      pending.complete(const Right([]));
      await pumpEventQueue();
      expect(bloc.state.day, isA<AppointmentFailure>());
    },
  );
  test('Closed calendar ignores late responses', () async {
    final repo = AppointmentsFixture();
    final pending = Completer<Either<Failure, AppointmentMonth>>();
    repo.monthHandler = (_) => pending.future;
    final bloc = AppointmentsBloc(
      appointmentsRepository: repo,
      clock: AppointmentsFixtureClock(),
    );
    bloc.add(AppointmentsStarted(authenticated: true));
    await bloc.close();
    pending.complete(Right(repo.content.month(DateTime.utc(2026, 10))));
    await pumpEventQueue();
    expect(repo.dayCalls, 0);
  });
  test('Today updates without changing selected month or day', () async {
    final clock = AppointmentsFixtureClock();
    final bloc = AppointmentsBloc(
      appointmentsRepository: AppointmentsFixture(),
      clock: clock,
    );
    addTearDown(bloc.close);
    bloc.add(AppointmentsStarted(authenticated: true));
    await pumpEventQueue();
    clock.date = DateTime(2026, 11, 1);
    bloc.add(AppointmentsTodayUpdated());
    await pumpEventQueue();
    expect(bloc.state.today, DateTime.utc(2026, 11, 1));
    expect(bloc.state.month, DateTime.utc(2026, 10));
    expect(bloc.state.selectedDay.day, 30);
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
