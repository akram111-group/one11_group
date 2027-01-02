import 'package:dartz/dartz.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/features/auth/domain/repositories/verification_repository.dart';
import 'package:one11_group/injection.dart';

class VerificationFixture implements VerificationRepository {
  int verifies = 0;
  int resends = 0;
  SignInVerificationRequired? last;
  String? lastCode;
  Failure? failure;
  @override
  Future<Either<Failure, SessionTokens>> verify(
    SignInVerificationRequired challenge,
    String code,
  ) async {
    verifies++;
    last = challenge;
    lastCode = code;
    if (failure != null) return Left(failure!);
    return code == '012345'
        ? const Right(SessionTokens(accessToken: 'verified-test-only'))
        : const Left(
            ServerFailure(
              errorCode: ServerErrorCode.invalidData,
              statusCode: 400,
              message: 'OTP does not match!',
            ),
          );
  }

  @override
  Future<Either<Failure, Unit>> resend(
    SignInVerificationRequired challenge,
  ) async {
    resends++;
    last = challenge;
    return failure == null ? const Right(unit) : Left(failure!);
  }

  static Future<VerificationFixture> install() async {
    await getIt.unregister<VerificationRepository>();
    final fixture = VerificationFixture();
    getIt.registerSingleton<VerificationRepository>(fixture);
    return fixture;
  }
}
