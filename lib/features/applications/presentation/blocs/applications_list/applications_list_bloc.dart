import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/application.dart';
import '../../../domain/repositories/applications_repository.dart';

part 'applications_list_event.dart';
part 'applications_list_state.dart';

@injectable
class ApplicationsListBloc
    extends Bloc<ApplicationsListEvent, ApplicationsListState> {
  ApplicationsListBloc({required this.applicationsRepository})
    : super(const ApplicationsListInitial()) {
    on<ApplicationsListFetchRequested>(_onFetchRequested);
  }

  final ApplicationsRepository applicationsRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    ApplicationsListFetchRequested event,
    Emitter<ApplicationsListState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(ApplicationsListLoading(state.data));
    final result = await applicationsRepository.getApplications();
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(ApplicationsListFailure(failure, state.data)),
      (data) => emit(
        data.isEmpty
            ? const ApplicationsListEmpty()
            : ApplicationsListSuccessful(data),
      ),
    );
  }
}
