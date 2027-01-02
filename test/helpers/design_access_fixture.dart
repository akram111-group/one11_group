import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/domain/repositories/portal_access_repository.dart';
import 'package:one11_group/features/community/domain/entities/community_overview.dart';
import 'package:one11_group/features/community/domain/repositories/community_browse_repository.dart';

/// Explicit visual-test access fixture; production always checks the profile.
class DesignPortalAccessFixture implements PortalAccessRepository {
  @override
  Future<Either<Failure, PortalGrant>> check(
    PortalFeature feature, {
    bool reuseGuardCheck = false,
  }) async => const Right(PortalGrant());
}

class DesignCommunityBrowseFixture implements CommunityBrowseRepository {
  @override
  Future<Either<Failure, CommunityOverview>> getOverview() async =>
      Right(CommunityOverview(communities: const [], joinedIds: {}));
}
