part of 'application_answer_bloc.dart';

sealed class ApplicationAnswerEvent {
  const ApplicationAnswerEvent();
}

final class ApplicationAnswerSubmitted extends ApplicationAnswerEvent {
  const ApplicationAnswerSubmitted({
    required this.applicationId,
    required this.task,
    required this.text,
    this.slot,
  });
  final String applicationId;
  final ApplicationTask task;
  final String text;
  final DateTime? slot;
}
