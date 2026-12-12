import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/home_overview.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/local/home_design_content.dart';

@LazySingleton(as: HomeRepository)
class DesignHomeRepository extends BaseRepositoryImpl
    implements HomeRepository {
  DesignHomeRepository(this._content);
  final HomeDesignContent _content;
  @override
  Future<Either<Failure, HomeOverview>> getOverview() async =>
      Right(_content.read());
}
