import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/community/domain/entities/community_setup.dart';
import 'package:one11_group/features/community/domain/repositories/community_repository.dart';
import 'package:one11_group/injection.dart';

/// Figma sample identity/catalog only for explicit design previews and tests.
class CommunityFixture implements CommunityRepository {
  @override
  Future<Either<Failure, List<CommunityChoice>>> getCommunities(
    String nationality,
  ) async => Right(setup.communities);
  CommunitySetup setup = CommunitySetup(
    name: 'Angel Test',
    mobile: '+971 50 123 4567',
    avatar: Uri(scheme: 'asset', path: Assets.icons.png.account.avatar.path),
    nationalityId: 'ae',
    communityId: 'dubai',
    nationalities: const [
      CommunityChoice(
        id: 'ae',
        name: 'United Arab Emirates',
        arabicName: 'الإمارات العربية المتحدة',
      ),
      CommunityChoice(id: 'ca', name: 'Canada', arabicName: 'كندا'),
    ],
    communities: const [
      CommunityChoice(id: 'dubai', name: 'Dubai', arabicName: 'دبي'),
      CommunityChoice(id: 'abudhabi', name: 'Abu Dhabi', arabicName: 'أبوظبي'),
    ],
  );
  Failure? loadFailure, joinFailure;
  int loads = 0, joins = 0;
  CommunityMembershipInput? last;
  ProfilePhotoUpload? lastPhoto;
  @override
  Future<Either<Failure, CommunitySetup>> getSetup() async {
    loads++;
    return loadFailure == null ? Right(setup) : Left(loadFailure!);
  }

  @override
  Future<Either<Failure, Unit>> join(
    CommunityMembershipInput input, {
    ProfilePhotoUpload? photo,
  }) async {
    joins++;
    last = input;
    lastPhoto = photo;
    return joinFailure == null ? const Right(unit) : Left(joinFailure!);
  }

  static Future<CommunityFixture> install() async {
    await getIt.unregister<CommunityRepository>();
    final fixture = CommunityFixture();
    getIt.registerSingleton<CommunityRepository>(fixture);
    return fixture;
  }
}
