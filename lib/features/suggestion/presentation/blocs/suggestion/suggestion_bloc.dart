import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/suggestion.dart';
import '../../../domain/repositories/suggestion_repository.dart';

part 'suggestion_event.dart';
part 'suggestion_state.dart';

@injectable
class SuggestionBloc extends Bloc<SuggestionEvent, SuggestionState> {
  SuggestionBloc({required this.suggestionRepository})
    : super(const SuggestionInitial()) {
    on<SuggestionSubmitted>(_onSubmitted);
  }

  final SuggestionRepository suggestionRepository;

  Future<void> _onSubmitted(
    SuggestionSubmitted event,
    Emitter<SuggestionState> emit,
  ) async {
    final suggestion = event.suggestion;

    if (isClosed || state is SuggestionLoading) return;
    emit(SuggestionLoading(state.data));
    final result = await suggestionRepository.send(suggestion);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(SuggestionFailure(failure, state.data)),
      (data) => emit(SuggestionSuccessful(data)),
    );
  }
}
