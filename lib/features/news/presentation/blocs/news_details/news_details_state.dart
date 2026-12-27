part of 'news_details_bloc.dart';

abstract class NewsDetailsState {
  const NewsDetailsState();

  NewsArticle? get visibleNews => null;
}

class NewsDetailsInitial extends NewsDetailsState {
  const NewsDetailsInitial();
}

class NewsDetailsLoading extends NewsDetailsState {
  const NewsDetailsLoading({this.previewNews});

  final NewsArticle? previewNews;

  @override
  NewsArticle? get visibleNews => previewNews;
}

class NewsDetailsSuccessful extends NewsDetailsState {
  const NewsDetailsSuccessful(this.news);

  final NewsArticleDetail news;

  @override
  NewsArticle get visibleNews => news.article;
}

class NewsDetailsEmpty extends NewsDetailsState {
  const NewsDetailsEmpty({this.previewNews});

  final NewsArticle? previewNews;

  @override
  NewsArticle? get visibleNews => previewNews;
}

class NewsDetailsFailure extends NewsDetailsState {
  const NewsDetailsFailure(this.failure, {this.previewNews});

  final Failure failure;
  final NewsArticle? previewNews;

  @override
  NewsArticle? get visibleNews => previewNews;
}
