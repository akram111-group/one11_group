import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/application.dart';
import '../../../domain/repositories/applications_repository.dart';

part 'application_details_event.dart';
part 'application_details_state.dart';

@injectable
class ApplicationDetailsBloc
    extends Bloc<ApplicationDetailsEvent, ApplicationDetailsState> {
  ApplicationDetailsBloc({required this.applicationsRepository})
    : super(const ApplicationDetailsInitial()) {
    on<ApplicationDetailsFetchRequested>(_onFetchRequested);
  }

  final ApplicationsRepository applicationsRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    ApplicationDetailsFetchRequested event,
    Emitter<ApplicationDetailsState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(
      ApplicationDetailsLoading(
        state.data?.id == event.applicationId ? state.data : null,
      ),
    );
    final result = await applicationsRepository.getApplication(
      event.applicationId,
      familyRoot: event.familyRoot,
    );
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(ApplicationDetailsFailure(failure, state.data)),
      (data) => emit(ApplicationDetailsSuccessful(data)),
    );
  }
}
