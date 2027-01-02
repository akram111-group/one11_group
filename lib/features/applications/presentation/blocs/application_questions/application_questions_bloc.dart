import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../data/repositories/application_intake_repository.dart';
import '../../../domain/entities/application_intake.dart';

part 'application_questions_event.dart';
part 'application_questions_state.dart';

@injectable
class ApplicationQuestionsBloc
    extends Bloc<ApplicationQuestionsEvent, ApplicationQuestionsState> {
  ApplicationQuestionsBloc({
    @factoryParam required this.applicationIntakeRepository,
  }) : super(const ApplicationQuestionsInitial()) {
    on<ApplicationQuestionsRequested>(_onRequested);
  }

  final ApplicationIntakeRepository applicationIntakeRepository;
  int _revision = 0;
  Future<void> _onRequested(
    ApplicationQuestionsRequested event,
    Emitter<ApplicationQuestionsState> emit,
  ) async {
    final revision = ++_revision;
    emit(const ApplicationQuestionsLoading());
    final result = await applicationIntakeRepository.questions(
      event.destination,
    );
    if (isClosed || emit.isDone || revision != _revision) return;
    result.fold(
      (failure) => emit(ApplicationQuestionsFailure(failure)),
      (data) => emit(ApplicationQuestionsSuccessful(data)),
    );
  }
}
