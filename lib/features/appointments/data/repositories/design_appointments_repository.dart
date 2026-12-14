import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/appointments_repository.dart';
import '../datasources/local/appointments_design_content.dart';

@LazySingleton(as: AppointmentsRepository)
class DesignAppointmentsRepository implements AppointmentsRepository {
  DesignAppointmentsRepository(this._content);
  final AppointmentsDesignContent _content;
  @override
  Future<Either<Failure, AppointmentMonth>> getMonth(DateTime month) async =>
      Right(_content.month(month));
  @override
  Future<Either<Failure, List<Appointment>>> getDay(DateTime day) async {
    return Right(
      _content.all
          .where((item) => AppointmentDates.sameDay(day, item.displayStart))
          .toList(),
    );
  }

  @override
  Future<Either<Failure, List<Appointment>>> getList() async =>
      Right(List.unmodifiable(_content.all));
}
