import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../domain/entities/community_setup.dart';
import '../../domain/repositories/community_repository.dart';

class PendingCommunityRepository implements CommunityRepository {
  @override
  Future<Either<Failure, List<CommunityChoice>>> getCommunities(
    String nationality,
  ) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
  @override
  Future<Either<Failure, CommunitySetup>> getSetup() async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
  @override
  Future<Either<Failure, Unit>> join(
    CommunityMembershipInput input, {
    ProfilePhotoUpload? photo,
  }) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
