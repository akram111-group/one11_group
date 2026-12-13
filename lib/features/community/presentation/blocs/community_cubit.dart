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
