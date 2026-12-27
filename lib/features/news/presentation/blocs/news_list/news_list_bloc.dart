import 'dart:async';

import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/data/utils/api_fields.dart';
import '../../../../../core/data/utils/public_catalogue_cache.dart';
import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/bloc_storage.dart';
import '../../../domain/entities/news_catalogue.dart';
import '../../../domain/repositories/news_repository.dart';

part 'news_list_event.dart';
part 'news_list_state.dart';

@injectable
class NewsListBloc extends HydratedBloc<NewsListEvent, NewsListState> {
  NewsListBloc({required this.newsRepository})
    : _cache = PublicCatalogueCache(newsRepository),
      super(const NewsListInitial(), storage: catalogueStorage()) {
    on<NewsListStarted>(_onStarted);
  }

  final PublicCatalogueCache<NewsCatalogue> _cache;
  @override
  String get storagePrefix => 'news-list.public.v1.';
  @override
  String get id => _cache.id;

  @override
  NewsListState? fromJson(Map<String, dynamic> json) {
    final data = _cache.read(json, () {
      final byId = <String, NewsCategory>{};
      for (final item in rows(json['categories'])) {
        final id = positiveId(item['id']).toString();
        if (byId.containsKey(id)) {
          throw const FormatException('Duplicate category');
        }
        byId[id] = NewsCategory(id: id, name: requiredText(item['name']));
      }
      final articles = <NewsArticle>[];
      final ids = <String>{};
      for (final item in rows(json['articles'])) {
        final id = positiveId(item['id']).toString();
        final category = byId[item['category']];
        if (!ids.add(id) || (item['category'] != null && category == null)) {
          throw const FormatException('Invalid news card');
        }
        articles.add(
          NewsArticle(
            id: id,
            category: category,
            featured: articles.isEmpty,
            title: requiredText(item['title']),
            arabicTitle: item['ar_title'] as String,
            publishedAt: DateTime.parse(requiredText(item['date'])),
            image: _cache.readImage(item['image']),
            summary: item['summary'] as String?,
            arabicSummary: item['ar_summary'] as String?,
          ),
        );
      }
      return NewsCatalogue(
        articles: articles,
        categories: byId.values.toList(),
      );
    });
    if (data == null) return null;
    _needsImageRefresh = json['refreshImages'] == true;
    return data.articles.isEmpty
        ? NewsListEmpty(data)
        : NewsListSuccessful(data);
  }

  @override
  Map<String, dynamic>? toJson(NewsListState state) {
    if (state is! NewsListSuccessful && state is! NewsListEmpty) return null;
    final data = state.catalogue!;
    return _cache.write(
      data,
      () => {
        if (data.articles.any(
          (a) => a.image != null && _cache.image(a.image) == null,
        ))
          'refreshImages': true,
        'categories': [
          for (final c in data.categories) {'id': c.id, 'name': c.name},
        ],
        'articles': [
          for (final a in data.articles)
            {
              'id': a.id,
              'category': a.categoryId,
              'title': a.title,
              'ar_title': a.arabicTitle,
              'date': a.publishedAt.toIso8601String(),
              'image': _cache.image(a.image),
              if (a.featured) 'summary': a.summary,
              if (a.featured) 'ar_summary': a.arabicSummary,
            },
        ],
      },
    );
  }

  final NewsRepository newsRepository;
  Completer<void>? _refresh;

  // Avoid a second full feed download competing with the visible photos.
  // Pull-to-refresh always bypasses this short automatic refresh window.
  bool _needsImageRefresh = false;
  bool get hasRecentCatalogue =>
      !_needsImageRefresh &&
      state is NewsListSuccessful &&
      _cache.isYoungerThan(const Duration(minutes: 5));

  Future<void> _onStarted(
    NewsListStarted event,
    Emitter<NewsListState> emit,
  ) async {
    if (state is NewsListLoading ||
        (!event.forceRefresh && hasRecentCatalogue)) {
      return;
    }
    final previous = state.catalogue;
    emit(NewsListLoading(previous));
    try {
      final result = await newsRepository.getCatalogue();
      if (isClosed || emit.isDone) return;
      result.fold((failure) => emit(NewsListFailure(failure, previous)), (
        catalogue,
      ) {
        _needsImageRefresh = false;
        emit(
          catalogue.articles.isEmpty
              ? NewsListEmpty(catalogue)
              : NewsListSuccessful(catalogue),
        );
      });
    } finally {
      _finishRefresh();
    }
  }

  Future<void> refresh() {
    if (isClosed) return Future.value();
    if (_refresh != null) return _refresh!.future;
    final pending = _refresh = Completer<void>();
    if (state is! NewsListLoading) {
      add(const NewsListStarted(forceRefresh: true));
    }
    return pending.future;
  }

  void _finishRefresh() {
    _refresh?.complete();
    _refresh = null;
  }

  @override
  Future<void> close() {
    _finishRefresh();
    return super.close();
  }
}
