import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/news/data/datasources/local/news_design_content.dart';
import 'package:one11_group/features/news/domain/entities/news_catalogue.dart';
import 'package:one11_group/features/news/domain/entities/news_article_detail.dart';
import 'package:one11_group/features/news/domain/repositories/news_repository.dart';

class NewsFixture implements NewsRepository {
  NewsCatalogue catalogue = NewsDesignContent().read();
  Failure? failure;
  int calls = 0;
  @override
  Future<Either<Failure, NewsCatalogue>> getCatalogue() async {
    calls++;
    return failure == null ? Right(catalogue) : Left(failure!);
  }

  @override
  Future<Either<Failure, NewsArticleDetail>> getArticle(String id) async {
    if (failure != null) return Left(failure!);
    final articles = catalogue.articles.where((article) => article.id == id);
    if (articles.isEmpty) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
    }
    return Right(NewsDesignContent().detail(articles.first));
  }
}
