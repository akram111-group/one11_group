part of 'suggestion_bloc.dart';

sealed class SuggestionEvent {}

final class SuggestionSubmitted extends SuggestionEvent {
  SuggestionSubmitted(this.suggestion);
  final Suggestion suggestion;
}
