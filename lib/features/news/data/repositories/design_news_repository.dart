import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/news_catalogue.dart';
import '../../domain/entities/news_article_detail.dart';
import '../../domain/repositories/news_repository.dart';
import '../datasources/local/news_design_content.dart';

@LazySingleton(as: NewsRepository)
class DesignNewsRepository extends BaseRepositoryImpl
    implements NewsRepository {
  DesignNewsRepository(this._content);
  final NewsDesignContent _content;
  @override
  Future<Either<Failure, NewsCatalogue>> getCatalogue() async =>
      Right(_content.read());
  @override
  Future<Either<Failure, NewsArticleDetail>> getArticle(String id) async {
    final articles = _content.read().articles.where(
      (article) => article.id == id,
    );
    if (articles.isEmpty) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
    }
    return Right(_content.detail(articles.first));
  }
}
