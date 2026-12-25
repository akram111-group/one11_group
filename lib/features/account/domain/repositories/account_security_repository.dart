import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../entities/password_change.dart';
import '../entities/pin_reset_token.dart';
import '../entities/safety_box_pin.dart';

abstract interface class AccountSecurityRepository {
  Future<Either<Failure, Unit>> changePassword(PasswordChange input);
  Future<Either<Failure, SafetyBoxPinStatus>> changePin(
    SafetyBoxPin current,
    SafetyBoxPin replacement,
  );
  Future<Either<Failure, SafetyBoxPinStatus>> confirmPinReset(
    PinResetToken token,
  );
}
