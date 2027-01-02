import 'package:dartz/dartz.dart';

import '../entities/sign_in_result.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/sign_in_credentials.dart';

abstract interface class SignInRepository {
  Future<Either<Failure, SignInResult>> signIn(SignInCredentials credentials);
  Future<Either<Failure, SignInResult>> signInWithUaePass();
}
