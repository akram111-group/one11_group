import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/news_catalogue.dart';
import '../entities/news_article_detail.dart';

abstract class NewsRepository {
  Future<Either<Failure, NewsCatalogue>> getCatalogue();
  Future<Either<Failure, NewsArticleDetail>> getArticle(String id);
}
