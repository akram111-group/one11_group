import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/repositories/news_bookmarks_repository.dart';

part 'news_bookmark_event.dart';
part 'news_bookmark_state.dart';

@injectable
class NewsBookmarkBloc extends Bloc<NewsBookmarkEvent, NewsBookmarkState> {
  NewsBookmarkBloc({required this.newsBookmarksRepository})
    : super(const NewsBookmarkInitial()) {
    on<NewsBookmarkRequested>(_onRequested);
    on<NewsBookmarkToggleRequested>(_onToggleRequested);
  }

  final NewsBookmarksRepository newsBookmarksRepository;

  Future<void> _onRequested(
    NewsBookmarkRequested event,
    Emitter<NewsBookmarkState> emit,
  ) async {
    final id = event.id;

    if (isClosed || state is NewsBookmarkLoading) return;
    emit(NewsBookmarkLoading(state.saved));
    final result = await newsBookmarksRepository.isSaved(id);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(NewsBookmarkFailure(failure, state.saved)),
      (data) => emit(NewsBookmarkSuccessful(data)),
    );
  }

  Future<void> _onToggleRequested(
    NewsBookmarkToggleRequested event,
    Emitter<NewsBookmarkState> emit,
  ) async {
    final id = event.id;

    if (isClosed || state is NewsBookmarkLoading) return;
    if (state.saved == null) {
      await _onRequested(NewsBookmarkRequested(id), emit);
      return;
    }
    final saved = !state.saved!;
    emit(NewsBookmarkLoading(state.saved));
    final result = await newsBookmarksRepository.setSaved(id, saved);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(NewsBookmarkFailure(failure, state.saved)),
      (data) => emit(NewsBookmarkSuccessful(data)),
    );
  }
}
