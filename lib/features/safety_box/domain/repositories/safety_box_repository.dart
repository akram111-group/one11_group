import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/safety_box_pin_status.dart';

abstract interface class SafetyBoxRepository {
  Future<Either<Failure, SafetyBoxPinStatus>> getPinStatus();
}
