import '../../../../core/data/utils/network/pending_reads.dart';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/public_catalogue_cache.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/news_catalogue.dart';
import '../../domain/entities/news_article_detail.dart';
import '../../domain/repositories/news_repository.dart';
import '../datasources/news_remote_datasource.dart';
import '../models/news_content_model.dart';

@LazySingleton(as: NewsRepository)
class NewsRepositoryImpl extends BaseRepositoryImpl
    implements NewsRepository, PublicCatalogueSource {
  NewsRepositoryImpl(this.remote, this.configuration)
    : mapper = NewsContentModel(Uri.parse(configuration.baseUrl));
  final NewsRemoteDataSource remote;
  @override
  final Configuration configuration;
  final NewsContentModel mapper;
  Object? _data(HttpResponse<dynamic> response) {
    final raw = response.data;
    if (response.response.statusCode != 200 ||
        raw is! Map ||
        raw['error'] != null ||
        raw['errors'] != null ||
        !raw.containsKey('data')) {
      throw const FormatException('Invalid News response');
    }
    return raw['data'];
  }

  final _feed = PendingReads<String, Either<Failure, NewsCatalogue>>();
  final _details = PendingReads<String, Either<Failure, NewsArticleDetail>>();

  @override
  Future<Either<Failure, NewsCatalogue>> getCatalogue() =>
      _feed.run('feed', _loadFeed);

  Future<Either<Failure, NewsCatalogue>> _loadFeed() => request(() async {
    // This endpoint has no page/category filtering: never silently truncate it.
    final responses = await Future.wait([
      remote.articles(1),
      remote.categories(),
    ]);
    return mapper.catalogue(_data(responses[0]), _data(responses[1]));
  });
  @override
  Future<Either<Failure, NewsArticleDetail>> getArticle(String id) =>
      _details.run(id, () => _loadArticle(id));

  Future<Either<Failure, NewsArticleDetail>> _loadArticle(String id) async {
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(id)) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
    }
    final result = await request<NewsArticleDetail?>(() async {
      final raw = _data(await remote.article(id));
      if (raw is! Map || raw['status'] is! String) {
        throw const FormatException('Invalid article status');
      }
      if (raw['status'] != 'active') return null;
      return mapper.detail(raw, id);
    });
    return result.fold(
      (failure) => Left(failure),
      (detail) => detail == null
          ? const Left(ServerFailure(errorCode: ServerErrorCode.notFound))
          : Right(detail),
    );
  }
}
