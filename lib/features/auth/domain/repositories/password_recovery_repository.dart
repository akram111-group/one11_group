import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/sign_in_result.dart';

abstract class PasswordRecoveryRepository {
  Future<Either<Failure, Unit>> requestCode(
    SignInVerificationRequired destination,
  );
  Future<Either<Failure, Unit>> resend();
  Future<Either<Failure, Unit>> verify(String code);
  Future<Either<Failure, Unit>> changePassword(
    String password,
    String confirmation,
  );
  void clearVerification({required bool keepDestination});
  void dispose();
}
