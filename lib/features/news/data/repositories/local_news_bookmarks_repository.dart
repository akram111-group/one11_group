import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/news_bookmarks_repository.dart';

@LazySingleton(as: NewsBookmarksRepository)
class LocalNewsBookmarksRepository implements NewsBookmarksRepository {
  LocalNewsBookmarksRepository(this._preferences);
  final SharedPreferences _preferences;
  static const _key = 'news_saved_article_ids';
  @override
  Future<Either<Failure, bool>> isSaved(String articleId) async {
    try {
      return Right(
        (_preferences.getStringList(_key) ?? []).contains(articleId),
      );
    } on Exception {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, bool>> setSaved(String articleId, bool saved) async {
    try {
      final ids = {...?_preferences.getStringList(_key)};
      saved ? ids.add(articleId) : ids.remove(articleId);
      if (!await _preferences.setStringList(_key, ids.toList()..sort())) {
        return const Left(CacheFailure());
      }
      return Right(saved);
    } on Exception {
      return const Left(CacheFailure());
    }
  }
}
