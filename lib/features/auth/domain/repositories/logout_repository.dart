import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';

abstract class LogoutRepository {
  Future<Either<Failure, Unit>> logout();
}
