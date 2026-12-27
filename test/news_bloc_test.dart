import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/news/domain/entities/news_article_detail.dart';
import 'package:one11_group/features/news/domain/entities/news_catalogue.dart';
import 'package:one11_group/features/news/domain/repositories/news_repository.dart';
import 'package:one11_group/features/news/presentation/blocs/news_details/news_details_bloc.dart';
import 'package:one11_group/features/news/presentation/blocs/news_list/news_list_bloc.dart';

class _Repository implements NewsRepository {
  final requests = <String, Completer<Either<Failure, NewsArticleDetail>>>{};
  final catalogue = Completer<Either<Failure, NewsCatalogue>>();

  @override
  Future<Either<Failure, NewsArticleDetail>> getArticle(String id) =>
      (requests[id] = Completer<Either<Failure, NewsArticleDetail>>()).future;

  @override
  Future<Either<Failure, NewsCatalogue>> getCatalogue() => catalogue.future;
}

NewsArticle _article(String id) => NewsArticle(
  id: id,
  title: 'Story',
  arabicTitle: 'خبر',
  image: null,
  publishedAt: DateTime.utc(2026),
);

void main() {
  late _Repository repository;
  late NewsDetailsBloc details;
  setUp(() {
    repository = _Repository();
    details = NewsDetailsBloc(newsRepository: repository);
  });
  tearDown(() => details.close());

  test('detail preview survives loading, failure and an empty retry', () async {
    final preview = _article('a');
    expect(details.state, isA<NewsDetailsInitial>());
    for (final failed in [true, false]) {
      final loading = details.stream.first;
      details.add(
        NewsDetailsFetchRequested(articleId: preview.id, previewNews: preview),
      );
      expect(await loading, isA<NewsDetailsLoading>());
      expect(details.state.visibleNews, same(preview));
      final complete = details.stream.first;
      repository.requests['a']!.complete(
        failed
            ? const Left(CacheFailure())
            : Right(NewsArticleDetail(article: _article(' '))),
      );
      expect(
        await complete,
        failed ? isA<NewsDetailsFailure>() : isA<NewsDetailsEmpty>(),
      );
      expect(details.state.visibleNews, same(preview));
    }
  });

  test('a late response cannot replace the newly selected article', () async {
    for (final id in ['a', 'b']) {
      final loading = details.stream.first;
      details.add(NewsDetailsFetchRequested(articleId: id));
      await loading;
    }
    final complete = details.stream.first;
    repository.requests['b']!.complete(
      Right(NewsArticleDetail(article: _article('b'))),
    );
    expect(await complete, isA<NewsDetailsSuccessful>());
    repository.requests['a']!.complete(const Left(CacheFailure()));
    await Future<void>.delayed(Duration.zero);
    expect(details.state.visibleNews?.id, 'b');
  });

  test(
    'empty catalogue has its own state and refreshes share one request',
    () async {
      final list = NewsListBloc(newsRepository: repository);
      addTearDown(list.close);
      final refresh = list.refresh();
      expect(list.refresh(), same(refresh));
      repository.catalogue.complete(Right(NewsCatalogue(articles: const [])));
      await refresh;
      expect(list.state, isA<NewsListEmpty>());
    },
  );
}
