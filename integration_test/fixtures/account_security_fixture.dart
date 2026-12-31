import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/utils/biometric_utils.dart';
import 'package:one11_group/features/account/domain/entities/password_change.dart';
import 'package:one11_group/features/account/domain/entities/pin_reset_token.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/account/domain/repositories/account_security_repository.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/injection.dart';
import 'biometric_fixture.dart';

/// Explicit UI/native fixture; never changes real credentials or sends messages.
class AccountSecurityFixture implements AccountSecurityRepository {
  final device = BiometricFixtureAuthenticator();
  Failure? failure;
  PasswordChange? password;
  String? oldPin, newPin, resetToken;
  int passwordCalls = 0, pinCalls = 0, resetCalls = 0;
  @override
  Future<Either<Failure, Unit>> changePassword(PasswordChange input) async {
    passwordCalls++;
    password = input;
    return failure == null ? const Right(unit) : Left(failure!);
  }

  @override
  Future<Either<Failure, SafetyBoxPinStatus>> changePin(
    SafetyBoxPin current,
    SafetyBoxPin replacement,
  ) async {
    pinCalls++;
    oldPin = current.value;
    newPin = replacement.value;
    return failure == null
        ? const Right(SafetyBoxPinStatus.configured)
        : Left(failure!);
  }

  @override
  Future<Either<Failure, SafetyBoxPinStatus>> confirmPinReset(
    PinResetToken token,
  ) async {
    resetCalls++;
    resetToken = token.value;
    return failure == null
        ? const Right(SafetyBoxPinStatus.notSet)
        : Left(failure!);
  }

  static Future<AccountSecurityFixture> install() async {
    await getIt.unregister<AccountSecurityRepository>();
    final fixture = AccountSecurityFixture();
    await getIt.unregister<BiometricUtils>();
    getIt.registerSingleton<BiometricUtils>(BiometricUtils(fixture.device));
    getIt.registerSingleton<AccountSecurityRepository>(fixture);
    return fixture;
  }
}
