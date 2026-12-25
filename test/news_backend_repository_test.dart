import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/features/news/data/datasources/news_remote_datasource.dart';
import 'package:one11_group/features/news/data/models/news_content_model.dart';
import 'package:one11_group/features/news/data/repositories/news_repository_impl.dart';
import '../integration_test/fixtures/content_backend_fixture.dart';

Map<String, Object?> newsRow({int id = 1}) => {
  'id': id,
  'en_title': 'Live headline $id',
  'ar_title': null,
  'en_content':
      '<h3>Overview</h3><p>Paragraph &amp; details.</p><ul><li>First point</li></ul>',
  'ar_content': null,
  'thumbnail': 'files/news.webp',
  'publish_date': '2026-12-23',
  'status': 'active',
  'news_category_id': 17,
  'news_category': {'id': 17, 'name': 'Residency'},
};
void main() {
  late Dio dio;
  late ContentFixtureAdapter adapter;
  late NewsRepositoryImpl repository;
  final configuration = ContentFixtureConfiguration();
  setUp(() {
    adapter = ContentFixtureAdapter()
      ..handler = (r) async => ContentFixtureAdapter.json({
        'message': '',
        'data': r.path == 'active-news'
            ? [newsRow(), newsRow(id: 2)]
            : r.path == 'news-categories-list'
            ? [
                {'id': 17, 'name': 'Residency'},
              ]
            : newsRow(),
      });
    dio = Dio(
      BaseOptions(
        baseUrl: configuration.baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    repository = NewsRepositoryImpl(
      NewsRemoteDataSource(dio, configuration),
      configuration,
    );
  });
  tearDown(() => dio.close(force: true));
  test(
    'public list and categories use actual schema and preserve every returned article',
    () async {
      final result = (await repository.getCatalogue()).getOrElse(
        () => throw StateError('Failed'),
      );
      expect(result.articles.map((a) => a.id), ['1', '2']);
      expect(result.categories.single.id, '17');
      expect(result.categories.single.name, 'Residency');
      expect(result.articles.first.featured, isTrue);
      expect(result.articles.last.featured, isFalse);
      expect(result.articles.first.localizedTitle(true), 'Live headline 1');
      expect(result.articles.first.summary, 'Overview');
      final request = adapter.requests.firstWhere(
        (r) => r.path == 'active-news',
      );
      expect(request.queryParameters, {'card': 1});
      expect(
        adapter.requests.any((r) => r.path == 'news-categories-list'),
        isTrue,
      );
    },
  );
  test(
    'detail binds numeric route ID and displays full decoded body with English fallback',
    () async {
      final result = (await repository.getArticle(
        '1',
      )).getOrElse(() => throw StateError('Failed'));
      expect(adapter.requests.single.path, 'news/1');
      expect(result.body(true), [
        'Overview',
        'Paragraph & details.',
        '• First point',
      ]);
      expect(result.canonicalUrl, isNull);
      expect(result.readingMinutes, isNull);
      expect(result.article.image!.path, '/api/open-file');
    },
  );
  test(
    'HTML text conversion never renders or executes scripts, embedded frames or links',
    () {
      expect(
        NewsContentModel.paragraphs(
          '<h3>Heading</h3><p><b>Bold</b> <a href="javascript:alert(1)">link</a></p><script>secret()</script><iframe>hidden</iframe><ol><li>One</li><li>Two</li></ol>',
        ),
        ['Heading', 'Bold link', '• One', '• Two'],
      );
    },
  );
  test(
    'Arabic uses its complete body rather than mixing mismatched paragraph counts',
    () async {
      adapter.handler = (_) async => ContentFixtureAdapter.json({
        'data': {
          ...newsRow(),
          'ar_title': 'عنوان',
          'ar_content': '<p>فقرة واحدة.</p>',
        },
      });
      final result = (await repository.getArticle(
        '1',
      )).getOrElse(() => throw StateError('Failed'));
      expect(result.article.localizedTitle(true), 'عنوان');
      expect(result.body(true), ['فقرة واحدة.']);
      expect(result.body(false), hasLength(3));
    },
  );
  test(
    'empty list and categories stay empty without design headlines',
    () async {
      adapter.handler = (_) async => ContentFixtureAdapter.json({'data': []});
      final result = (await repository.getCatalogue()).getOrElse(
        () => throw StateError('Failed'),
      );
      expect(result.articles, isEmpty);
      expect(result.categories, isEmpty);
    },
  );
  test('inactive detail is not shown as active public news', () async {
    adapter.handler = (_) async => ContentFixtureAdapter.json({
      'data': {...newsRow(), 'status': 'inactive'},
    });
    expect((await repository.getArticle('1')).isLeft(), isTrue);
  });
  test('unknown or unsafe IDs are rejected before HTTP', () async {
    for (final id in ['0', '-1', '../profile', '1?x=1', 'design-id']) {
      expect((await repository.getArticle(id)).isLeft(), isTrue);
    }
    expect(adapter.requests, isEmpty);
  });
  test(
    'mismatched detail IDs and invalid dates fail instead of showing another article or today',
    () async {
      expect((await repository.getArticle('2')).isLeft(), isTrue);
      adapter.handler = (_) async => ContentFixtureAdapter.json({
        'data': {...newsRow(), 'publish_date': '2026-02-31'},
      });
      expect((await repository.getArticle('1')).isLeft(), isTrue);
    },
  );
  for (final status in [401, 403, 404, 429, 500, 503]) {
    test('HTTP $status produces a failure, not design fallback', () async {
      adapter.handler = (_) async =>
          ContentFixtureAdapter.json({'message': 'Failure'}, status: status);
      expect((await repository.getCatalogue()).isLeft(), isTrue);
      expect((await repository.getArticle('1')).isLeft(), isTrue);
    });
  }
}
