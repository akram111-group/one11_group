import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../services/domain/entities/service_detail.dart';
import '../../../data/repositories/application_intake_repository.dart';
import '../../../domain/entities/application_intake.dart';

part 'application_intake_options_event.dart';
part 'application_intake_options_state.dart';

@injectable
class ApplicationIntakeOptionsBloc
    extends Bloc<ApplicationIntakeOptionsEvent, ApplicationIntakeOptionsState> {
  ApplicationIntakeOptionsBloc({required this.applicationIntakeRepository})
    : super(const ApplicationIntakeOptionsInitial()) {
    on<ApplicationIntakeOptionsFetchRequested>(_onFetchRequested);
  }

  final ApplicationIntakeRepository applicationIntakeRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    ApplicationIntakeOptionsFetchRequested event,
    Emitter<ApplicationIntakeOptionsState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(ApplicationIntakeOptionsLoading(state.data));
    final result = await applicationIntakeRepository.load(event.service);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(ApplicationIntakeOptionsFailure(failure, state.data)),
      (data) => emit(ApplicationIntakeOptionsSuccessful(data)),
    );
  }
}
