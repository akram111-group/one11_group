import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/application.dart';
import '../../../domain/repositories/applications_repository.dart';

part 'application_fees_event.dart';
part 'application_fees_state.dart';

@injectable
class ApplicationFeesBloc
    extends Bloc<ApplicationFeesEvent, ApplicationFeesState> {
  ApplicationFeesBloc({required this.applicationsRepository})
    : super(const ApplicationFeesInitial()) {
    on<ApplicationFeesFetchRequested>(_onFetchRequested);
  }

  final ApplicationsRepository applicationsRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    ApplicationFeesFetchRequested event,
    Emitter<ApplicationFeesState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(ApplicationFeesLoading(state.data));
    final result = await applicationsRepository.getFees(event.applicationId);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(ApplicationFeesFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty
            ? const ApplicationFeesEmpty()
            : ApplicationFeesSuccessful(data),
      ),
    );
  }
}
