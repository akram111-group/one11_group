import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../domain/entities/community_setup.dart';
import '../../domain/repositories/community_repository.dart';

class CommunityEditorData {
  const CommunityEditorData(this.setup, {this.joined = false});
  final CommunitySetup setup;
  final bool joined;
}

@injectable
class CommunityCubit extends RequestCubit<CommunityEditorData> {
  CommunityCubit(this._repository);
  final CommunityRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(
      () async => (await _repository.getSetup()).map(CommunityEditorData.new),
    );
  }

  CommunitySetup _choices(
    CommunitySetup setup,
    String nationality,
    List<CommunityChoice> choices,
    String occupation,
  ) => CommunitySetup(
    name: setup.name,
    mobile: setup.mobile,
    avatar: setup.avatar,
    nationalities: setup.nationalities,
    nationalityId: nationality,
    communities: choices,
    communityId: choices.firstOrNull?.id,
    occupation: occupation,
  );

  Future<void> selectNationality(
    String nationality, {
    required String occupation,
  }) async {
    final setup = state.data?.setup;
    if (isClosed ||
        state.status == RequestStatus.loading ||
        setup == null ||
        !setup.nationalities.any((choice) => choice.id == nationality)) {
      return;
    }
    if (setup.nationalityId == nationality &&
        setup.communities.isNotEmpty &&
        state.status != RequestStatus.failure) {
      return;
    }
    final cleared = _choices(setup, nationality, [], occupation);
    emit(
      RequestState(
        status: RequestStatus.loading,
        data: CommunityEditorData(cleared),
      ),
    );
    await run(
      () async => (await _repository.getCommunities(nationality)).map(
        (choices) => CommunityEditorData(
          _choices(setup, nationality, choices, occupation),
        ),
      ),
    );
  }

  Future<void> join(
    CommunityMembershipInput input, {
    ProfilePhotoUpload? photo,
  }) async {
    final setup = state.data?.setup;
    if (isClosed || state.status == RequestStatus.loading || setup == null) {
      return;
    }
    await run(
      () async => (await _repository.join(
        input,
        photo: photo,
      )).map((_) => CommunityEditorData(setup, joined: true)),
    );
  }
}
