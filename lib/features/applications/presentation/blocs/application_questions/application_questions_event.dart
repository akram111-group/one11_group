part of 'application_questions_bloc.dart';

sealed class ApplicationQuestionsEvent {
  const ApplicationQuestionsEvent();
}

final class ApplicationQuestionsRequested extends ApplicationQuestionsEvent {
  const ApplicationQuestionsRequested({required this.destination});
  final int destination;
}
