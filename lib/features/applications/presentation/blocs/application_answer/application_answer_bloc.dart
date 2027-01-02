import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../data/repositories/application_task_answers.dart';
import '../../../domain/entities/application.dart';

part 'application_answer_event.dart';
part 'application_answer_state.dart';

@injectable
class ApplicationAnswerBloc
    extends Bloc<ApplicationAnswerEvent, ApplicationAnswerState> {
  ApplicationAnswerBloc({@factoryParam required this.applicationTaskAnswers})
    : super(const ApplicationAnswerInitial()) {
    on<ApplicationAnswerSubmitted>(_onSubmitted);
  }

  final ApplicationTaskAnswers applicationTaskAnswers;

  Future<void> _onSubmitted(
    ApplicationAnswerSubmitted event,
    Emitter<ApplicationAnswerState> emit,
  ) async {
    if (isClosed ||
        state is ApplicationAnswerLoading ||
        !applicationTaskAnswers.active) {
      return;
    }
    emit(const ApplicationAnswerLoading());
    final result = await applicationTaskAnswers.submit(
      event.applicationId,
      event.task,
      text: event.text,
      slot: event.slot,
    );
    if (isClosed || emit.isDone || !applicationTaskAnswers.active) return;
    if (result == AnswerResult.invalid || result == AnswerResult.unavailable) {
      emit(ApplicationAnswerFailure(result));
      return;
    }
    emit(ApplicationAnswerCompleted(result));
  }
}
