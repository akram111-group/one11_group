import 'package:dartz/dartz.dart';

import '../entities/failures.dart';

abstract interface class BaseRepository {
  Future<Either<Failure, T>> request<T>(Future<T> Function() body);
  Future<Either<Failure, T>> localRequest<T>(Future<T> Function() body);
}
