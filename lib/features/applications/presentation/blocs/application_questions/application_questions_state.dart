part of 'application_questions_bloc.dart';

sealed class ApplicationQuestionsState {
  const ApplicationQuestionsState([this.data]);

  final List<FormQuestion>? data;
  Failure? get failure => null;
}

final class ApplicationQuestionsInitial extends ApplicationQuestionsState {
  const ApplicationQuestionsInitial();
}

final class ApplicationQuestionsLoading extends ApplicationQuestionsState {
  const ApplicationQuestionsLoading([super.data]);
}

final class ApplicationQuestionsSuccessful extends ApplicationQuestionsState {
  const ApplicationQuestionsSuccessful(List<FormQuestion> super.data);
}

final class ApplicationQuestionsFailure extends ApplicationQuestionsState {
  const ApplicationQuestionsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
