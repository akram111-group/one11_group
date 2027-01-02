import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/community_overview.dart';

abstract interface class CommunityBrowseRepository {
  Future<Either<Failure, CommunityOverview>> getOverview();
}
