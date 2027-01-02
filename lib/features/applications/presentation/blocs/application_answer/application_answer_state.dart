part of 'application_answer_bloc.dart';

sealed class ApplicationAnswerState {
  const ApplicationAnswerState();
}

final class ApplicationAnswerInitial extends ApplicationAnswerState {
  const ApplicationAnswerInitial();
}

final class ApplicationAnswerLoading extends ApplicationAnswerState {
  const ApplicationAnswerLoading();
}

final class ApplicationAnswerFailure extends ApplicationAnswerState {
  const ApplicationAnswerFailure(this.result);
  final AnswerResult result;
}

final class ApplicationAnswerCompleted extends ApplicationAnswerState {
  const ApplicationAnswerCompleted(this.result);
  final AnswerResult result;
}
