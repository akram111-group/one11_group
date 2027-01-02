part of 'news_details_bloc.dart';

abstract class NewsDetailsEvent {
  const NewsDetailsEvent();
}

class NewsDetailsFetchRequested extends NewsDetailsEvent {
  const NewsDetailsFetchRequested({required this.articleId, this.previewNews});

  final String articleId;
  final NewsArticle? previewNews;
}
