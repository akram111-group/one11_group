part of 'suggestion_bloc.dart';

sealed class SuggestionState {
  const SuggestionState([this.data]);

  final Unit? data;
  Failure? get failure => null;
}

final class SuggestionInitial extends SuggestionState {
  const SuggestionInitial();
}

final class SuggestionLoading extends SuggestionState {
  const SuggestionLoading([super.data]);
}

final class SuggestionSuccessful extends SuggestionState {
  const SuggestionSuccessful(Unit super.data);
}

final class SuggestionFailure extends SuggestionState {
  const SuggestionFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
