import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/appointments/data/datasources/local/appointments_design_content.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/injection.dart';

Future<void> installDesignAppointments() async {
  await getIt.unregister<AppointmentsRepository>();
  getIt.registerSingleton<AppointmentsRepository>(AppointmentsFixture());
  await getIt.unregister<AppointmentsClock>();
  getIt.registerSingleton<AppointmentsClock>(AppointmentsFixtureClock());
}

class AppointmentsFixtureClock extends AppointmentsClock {
  DateTime date = DateTime(2026, 10, 29, 10);
  @override
  DateTime now() => date;
}

class AppointmentsFixture implements AppointmentsRepository {
  final content = AppointmentsDesignContent();
  List<Appointment>? listItems;
  Failure? monthFailure, dayFailure, listFailure;
  int monthCalls = 0, dayCalls = 0, listCalls = 0;
  Future<Either<Failure, AppointmentMonth>> Function(DateTime)? monthHandler;
  Future<Either<Failure, List<Appointment>>> Function(DateTime)? dayHandler;
  @override
  Future<Either<Failure, AppointmentMonth>> getMonth(
    DateTime month, {
    bool refresh = false,
  }) async {
    monthCalls++;
    if (monthHandler != null) return monthHandler!(month);
    return monthFailure == null
        ? Right(content.month(month))
        : Left(monthFailure!);
  }

  @override
  Future<Either<Failure, List<Appointment>>> getDay(DateTime day) async {
    dayCalls++;
    if (dayHandler != null) return dayHandler!(day);
    if (dayFailure != null) return Left(dayFailure!);
    return Right(
      content.all
          .where((item) => AppointmentDates.sameDay(day, item.displayStart))
          .toList(),
    );
  }

  @override
  Future<Either<Failure, List<Appointment>>> getList({
    bool refresh = false,
  }) async {
    listCalls++;
    return listFailure == null
        ? Right(listItems ?? content.all)
        : Left(listFailure!);
  }

  @override
  Future<Either<Failure, Appointment>> getDetails(Appointment event) async =>
      Right(event);
}
