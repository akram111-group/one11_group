import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/community_overview.dart';
import '../../../domain/repositories/community_browse_repository.dart';

part 'community_browse_event.dart';
part 'community_browse_state.dart';

@injectable
class CommunityBrowseBloc
    extends Bloc<CommunityBrowseEvent, CommunityBrowseState> {
  CommunityBrowseBloc({required this.repository})
    : super(const CommunityBrowseInitial()) {
    on<CommunityBrowseRequested>(_onRequested);
    on<CommunityBrowseReset>(_onReset);
  }

  int _requestRevision = 0;
  final CommunityBrowseRepository repository;

  Future<void> _onRequested(
    CommunityBrowseRequested event,
    Emitter<CommunityBrowseState> emit,
  ) async {
    if (isClosed || state is CommunityBrowseLoading) return;
    final requestRevision = ++_requestRevision;
    emit(CommunityBrowseLoading(state.data));
    final result = await repository.getOverview();
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(CommunityBrowseFailure(failure, state.data)),
      (data) => emit(CommunityBrowseSuccessful(data)),
    );
  }

  void _onReset(
    CommunityBrowseReset event,
    Emitter<CommunityBrowseState> emit,
  ) {
    ++_requestRevision;
    emit(const CommunityBrowseInitial());
  }
}
