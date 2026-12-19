import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/news_article_detail.dart';
import '../../domain/repositories/news_repository.dart';
import '../../domain/repositories/news_bookmarks_repository.dart';

@injectable
class NewsArticleCubit extends RequestCubit<NewsArticleDetail> {
  NewsArticleCubit(this._repository);
  final NewsRepository _repository;
  Future<void> load(String id) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.getArticle(id));
  }
}

@injectable
class NewsBookmarkCubit extends RequestCubit<bool> {
  NewsBookmarkCubit(this._repository);
  final NewsBookmarksRepository _repository;
  Future<void> load(String id) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.isSaved(id));
  }

  Future<void> toggle(String id) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    if (state.data == null) {
      await load(id);
      return;
    }
    final saved = !state.data!;
    await run(() => _repository.setSaved(id, saved));
  }
}
