import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_credentials.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/features/auth/domain/repositories/sign_in_repository.dart';
import 'package:one11_group/injection.dart';

/// Native UI tests never send login-triggered email/SMS messages.
class SignInFixture implements SignInRepository {
  SignInResult? outcome;
  Failure failure = const ServerFailure(
    errorCode: ServerErrorCode.serviceUnavailable,
  );
  int calls = 0;
  SignInCredentials? last;
  @override
  Future<Either<Failure, SignInResult>> signIn(
    SignInCredentials credentials,
  ) async {
    calls++;
    last = credentials;
    return outcome == null ? Left(failure) : Right(outcome!);
  }

  @override
  Future<Either<Failure, SignInResult>> signInWithUaePass() async =>
      Left(failure);
  static Future<SignInFixture> install() async {
    await getIt.unregister<SignInRepository>();
    final fixture = SignInFixture();
    getIt.registerSingleton<SignInRepository>(fixture);
    return fixture;
  }
}
