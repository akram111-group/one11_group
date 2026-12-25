import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/appointment.dart';

abstract class AppointmentsRepository {
  Future<Either<Failure, AppointmentMonth>> getMonth(
    DateTime month, {
    bool refresh = false,
  });
  Future<Either<Failure, List<Appointment>>> getDay(DateTime day);
  Future<Either<Failure, List<Appointment>>> getList({bool refresh = false});
  Future<Either<Failure, Appointment>> getDetails(Appointment event);
}
