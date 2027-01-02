import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../entities/community_setup.dart';

abstract interface class CommunityRepository {
  Future<Either<Failure, CommunitySetup>> getSetup();
  Future<Either<Failure, List<CommunityChoice>>> getCommunities(
    String nationality,
  );
  Future<Either<Failure, Unit>> join(
    CommunityMembershipInput input, {
    ProfilePhotoUpload? photo,
  });
}
