import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/home_overview.dart';

abstract class HomeRepository {
  Future<Either<Failure, HomeOverview>> getOverview({bool fresh = false});
  Future<Either<Failure, HomeServicePage>> searchServices(
    String query, {
    int page = 1,
    Future<void>? cancelled,
  });
}
