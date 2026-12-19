import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/models/session_tokens.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../../domain/repositories/sign_in_repository.dart';

/// Replace this binding with the real repository once API/UAE PASS contracts
/// arrive. Never invent an endpoint, account, session, or successful response.
@LazySingleton(as: SignInRepository)
class PendingSignInRepository extends BaseRepositoryImpl
    implements SignInRepository {
  static const _unavailable = Left<Failure, SessionTokens>(
    ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
  );

  @override
  Future<Either<Failure, SessionTokens>> signIn(
    SignInCredentials credentials,
  ) async => _unavailable;

  @override
  Future<Either<Failure, SessionTokens>> signInWithUaePass() async =>
      _unavailable;
}
