import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/news_article_detail.dart';
import '../../../domain/entities/news_catalogue.dart';
import '../../../domain/repositories/news_repository.dart';

part 'news_details_event.dart';
part 'news_details_state.dart';

@injectable
class NewsDetailsBloc extends Bloc<NewsDetailsEvent, NewsDetailsState> {
  NewsDetailsBloc({required this.newsRepository})
    : super(const NewsDetailsInitial()) {
    on<NewsDetailsFetchRequested>(_onFetchRequested);
  }

  final NewsRepository newsRepository;

  int _requestRevision = 0;

  Future<void> _onFetchRequested(
    NewsDetailsFetchRequested event,
    Emitter<NewsDetailsState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(NewsDetailsLoading(previewNews: event.previewNews));

    final result = await newsRepository.getArticle(event.articleId);
    if (isClosed || emit.isDone || revision != _requestRevision) return;

    result.fold(
      (failure) =>
          emit(NewsDetailsFailure(failure, previewNews: event.previewNews)),
      (news) {
        if (news.article.id.trim().isEmpty) {
          emit(NewsDetailsEmpty(previewNews: event.previewNews));
          return;
        }

        emit(NewsDetailsSuccessful(news));
      },
    );
  }
}
