import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../domain/entities/failures.dart';
import '../../domain/repositories/base_repository.dart';
import '../utils/network/api_error_mapper.dart';

/// Feature repositories extend this and keep backend details in their data layer.
class BaseRepositoryImpl implements BaseRepository {
  @override
  Future<Either<Failure, T>> request<T>(Future<T> Function() body) async {
    try {
      return Right(await body());
    } on DioException catch (error) {
      return Left(ApiErrorMapper.fromDio(error));
    } on FormatException {
      return const Left(ServerFailure(errorCode: ServerErrorCode.invalidData));
    }
    // Programming errors deliberately remain visible to tests and Crashlytics.
  }

  @override
  Future<Either<Failure, T>> localRequest<T>(Future<T> Function() body) async {
    try {
      return Right(await body());
    } on Exception {
      return const Left(CacheFailure());
    }
  }
}
