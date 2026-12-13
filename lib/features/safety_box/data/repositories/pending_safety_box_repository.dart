import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/safety_box_pin_status.dart';
import '../../domain/repositories/safety_box_repository.dart';

/// Replace this binding when the authenticated PIN-status API is supplied.
/// Never infer PIN state from login, local preferences or an unavailable API.
@LazySingleton(as: SafetyBoxRepository)
class PendingSafetyBoxRepository implements SafetyBoxRepository {
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> getPinStatus() async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
