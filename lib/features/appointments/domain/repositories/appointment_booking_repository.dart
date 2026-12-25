import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../applications/domain/entities/application.dart';
import '../entities/appointment.dart';
import '../entities/appointment_request.dart';

abstract interface class AppointmentBookingRepository {
  Future<Either<Failure, List<ApplicationRecord>>> options({
    Appointment? original,
  });
  Future<Either<Failure, AppointmentRequestResult>> submit(
    AppointmentRequest slot,
  );
}
