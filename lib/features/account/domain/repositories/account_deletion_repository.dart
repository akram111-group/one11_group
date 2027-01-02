import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';

abstract interface class AccountDeletionRepository {
  /// Resolves the current profile internally. Callers cannot supply a user ID.
  Future<Either<Failure, Unit>> deleteOwnAccount();
}
