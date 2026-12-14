import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';

abstract class NewsBookmarksRepository {
  Future<Either<Failure, bool>> isSaved(String articleId);
  Future<Either<Failure, bool>> setSaved(String articleId, bool saved);
}
