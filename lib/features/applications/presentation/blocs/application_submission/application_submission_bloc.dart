import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../data/models/family_member_draft.dart';
import '../../../data/repositories/application_files.dart';
import '../../../data/repositories/application_intake_repository.dart';
import '../../../domain/entities/application_intake.dart';

part 'application_submission_event.dart';
part 'application_submission_state.dart';

@injectable
class ApplicationSubmissionBloc
    extends Bloc<ApplicationSubmissionEvent, ApplicationSubmissionState> {
  ApplicationSubmissionBloc({
    @factoryParam required this.applicationIntakeRepository,
  }) : super(const ApplicationSubmissionInitial()) {
    on<ApplicationSubmissionRequested>(_onRequested);
  }

  final ApplicationIntakeRepository applicationIntakeRepository;

  Future<void> _onRequested(
    ApplicationSubmissionRequested event,
    Emitter<ApplicationSubmissionState> emit,
  ) async {
    if (isClosed ||
        state is ApplicationSubmissionLoading ||
        state is ApplicationSubmissionSuccessful) {
      return;
    }
    emit(const ApplicationSubmissionLoading());
    final result = await applicationIntakeRepository.submit(
      event.draft,
      event.files,
      family: event.family,
    );
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(
        ApplicationSubmissionFailure(
          failure,
          checkBeforeRetry: applicationIntakeRepository.checkBeforeRetry,
        ),
      ),
      (data) => emit(ApplicationSubmissionSuccessful(data)),
    );
  }
}
