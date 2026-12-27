import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/citizenship_programme.dart';
import '../../../domain/repositories/citizenship_repository.dart';

part 'citizenship_overview_event.dart';
part 'citizenship_overview_state.dart';

@injectable
class CitizenshipOverviewBloc
    extends Bloc<CitizenshipOverviewEvent, CitizenshipOverviewState> {
  CitizenshipOverviewBloc({required this.citizenshipRepository})
    : super(const CitizenshipOverviewInitial()) {
    on<CitizenshipOverviewFetchRequested>(_onFetchRequested);
  }

  final CitizenshipRepository citizenshipRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    CitizenshipOverviewFetchRequested event,
    Emitter<CitizenshipOverviewState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(CitizenshipOverviewLoading(state.data));
    final result = await citizenshipRepository.getOverview();
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(CitizenshipOverviewFailure(failure, state.data)),
      (data) => emit(CitizenshipOverviewSuccessful(data)),
    );
  }
}
