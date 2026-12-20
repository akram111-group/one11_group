import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/safety_box_pin_status.dart';
import '../../domain/repositories/safety_box_repository.dart';

/// Unavailable repository retained for explicit tests/previews; not injected.
/// Never infer PIN state from login, local preferences or an unavailable API.
class PendingSafetyBoxRepository implements SafetyBoxRepository {
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> getPinStatus() async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
