import 'package:dartz/dartz.dart';

import '../../../../core/data/models/session_tokens.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/sign_in_credentials.dart';

abstract interface class SignInRepository {
  Future<Either<Failure, SessionTokens>> signIn(SignInCredentials credentials);
  Future<Either<Failure, SessionTokens>> signInWithUaePass();
}
