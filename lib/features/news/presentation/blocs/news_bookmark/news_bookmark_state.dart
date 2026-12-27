part of 'news_bookmark_bloc.dart';

sealed class NewsBookmarkState {
  const NewsBookmarkState([this.saved]);
  final bool? saved;
}

final class NewsBookmarkInitial extends NewsBookmarkState {
  const NewsBookmarkInitial();
}

final class NewsBookmarkLoading extends NewsBookmarkState {
  const NewsBookmarkLoading(super.saved);
}

final class NewsBookmarkSuccessful extends NewsBookmarkState {
  const NewsBookmarkSuccessful(bool super.saved);
}

final class NewsBookmarkFailure extends NewsBookmarkState {
  const NewsBookmarkFailure(this.failure, super.saved);
  final Failure failure;
}
