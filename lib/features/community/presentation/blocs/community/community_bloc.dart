import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../account/domain/entities/profile_photo_upload.dart';
import '../../../domain/entities/community_setup.dart';
import '../../../domain/repositories/community_repository.dart';

part 'community_event.dart';
part 'community_state.dart';

@injectable
class CommunityBloc extends Bloc<CommunityEvent, CommunityState> {
  CommunityBloc({required this.communityRepository})
    : super(const CommunityInitial()) {
    on<CommunityRequested>(_onRequested);
    on<CommunityNationalitySelected>(_onNationalitySelected);
    on<CommunityJoinRequested>(_onJoinRequested);
  }

  int _requestRevision = 0;
  final CommunityRepository communityRepository;

  Future<void> _onRequested(
    CommunityRequested event,
    Emitter<CommunityState> emit,
  ) async {
    if (isClosed || state is CommunityLoading) return;
    final requestRevision = ++_requestRevision;
    emit(CommunityLoading(state.data));
    final result = (await communityRepository.getSetup()).map(
      CommunityEditorData.new,
    );
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(CommunityFailure(failure, state.data)),
      (data) => emit(CommunitySuccessful(data)),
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

  Future<void> _onNationalitySelected(
    CommunityNationalitySelected event,
    Emitter<CommunityState> emit,
  ) async {
    final nationality = event.nationality;
    final occupation = event.occupation;

    final setup = state.data?.setup;
    if (isClosed ||
        state is CommunityLoading ||
        setup == null ||
        !setup.nationalities.any((choice) => choice.id == nationality)) {
      return;
    }
    if (setup.nationalityId == nationality &&
        setup.communities.isNotEmpty &&
        state is! CommunityFailure) {
      return;
    }
    final cleared = _choices(setup, nationality, [], occupation);
    emit(CommunityLoading(CommunityEditorData(cleared)));
    final requestRevision = ++_requestRevision;
    final result = (await communityRepository.getCommunities(nationality)).map(
      (choices) => CommunityEditorData(
        _choices(setup, nationality, choices, occupation),
      ),
    );
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(CommunityFailure(failure, state.data)),
      (data) => emit(CommunitySuccessful(data)),
    );
  }

  Future<void> _onJoinRequested(
    CommunityJoinRequested event,
    Emitter<CommunityState> emit,
  ) async {
    final input = event.input;
    final photo = event.photo;

    final setup = state.data?.setup;
    if (isClosed || state is CommunityLoading || setup == null) {
      return;
    }
    final requestRevision = ++_requestRevision;
    emit(CommunityLoading(state.data));
    final result = (await communityRepository.join(
      input,
      photo: photo,
    )).map((_) => CommunityEditorData(setup, joined: true));
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(CommunityFailure(failure, state.data)),
      (data) => emit(CommunitySuccessful(data)),
    );
  }
}
