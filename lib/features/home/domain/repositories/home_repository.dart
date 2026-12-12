import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/home_overview.dart';

abstract class HomeRepository {
  Future<Either<Failure, HomeOverview>> getOverview();
}
