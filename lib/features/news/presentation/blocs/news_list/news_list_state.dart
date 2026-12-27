part of 'news_list_bloc.dart';

sealed class NewsListState {
  const NewsListState([this.catalogue]);
  final NewsCatalogue? catalogue;
}

class NewsListInitial extends NewsListState {
  const NewsListInitial();
}

class NewsListLoading extends NewsListState {
  const NewsListLoading(super.catalogue);
}

class NewsListSuccessful extends NewsListState {
  const NewsListSuccessful(NewsCatalogue super.catalogue);
}

class NewsListEmpty extends NewsListState {
  const NewsListEmpty(NewsCatalogue super.catalogue);
}

class NewsListFailure extends NewsListState {
  const NewsListFailure(this.failure, super.catalogue);
  final Failure failure;
}
