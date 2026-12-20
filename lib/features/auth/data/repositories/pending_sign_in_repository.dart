import 'package:dartz/dartz.dart';

import '../../domain/entities/sign_in_result.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../../domain/repositories/sign_in_repository.dart';

/// Unavailable fixture for isolated tests. Production uses SignInRepositoryImpl.
class PendingSignInRepository extends BaseRepositoryImpl
    implements SignInRepository {
  static const _unavailable = Left<Failure, SignInResult>(
    ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
  );

  @override
  Future<Either<Failure, SignInResult>> signIn(
    SignInCredentials credentials,
  ) async => _unavailable;

  @override
  Future<Either<Failure, SignInResult>> signInWithUaePass() async =>
      _unavailable;
}
