part of 'news_list_bloc.dart';

abstract class NewsListEvent {
  const NewsListEvent();
}

class NewsListStarted extends NewsListEvent {
  const NewsListStarted({this.forceRefresh = false});

  final bool forceRefresh;
}
