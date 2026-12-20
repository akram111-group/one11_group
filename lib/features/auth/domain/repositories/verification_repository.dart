import 'package:dartz/dartz.dart';
import '../../../../core/data/models/session_tokens.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/sign_in_result.dart';

abstract interface class VerificationRepository {
  Future<Either<Failure, SessionTokens>> verify(
    SignInVerificationRequired challenge,
    String code,
  );
  Future<Either<Failure, Unit>> resend(SignInVerificationRequired challenge);
}
