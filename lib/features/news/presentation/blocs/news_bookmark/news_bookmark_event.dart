part of 'news_bookmark_bloc.dart';

sealed class NewsBookmarkEvent {}

final class NewsBookmarkRequested extends NewsBookmarkEvent {
  NewsBookmarkRequested(this.id);
  final String id;
}

final class NewsBookmarkToggleRequested extends NewsBookmarkEvent {
  NewsBookmarkToggleRequested(this.id);
  final String id;
}
