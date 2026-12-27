import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import '../../../../core/utils/files/profile_image_url.dart';
import '../../domain/entities/news_catalogue.dart';
import '../../domain/entities/news_article_detail.dart';

/// Converts the documented public News schema into native presentation data.
class NewsContentModel {
  NewsContentModel(this.apiBase);
  final Uri apiBase;
  static int _id(Object? value) {
    if (value is! int || value <= 0) {
      throw const FormatException('Invalid news ID');
    }
    return value;
  }

  static String _text(Object? value, {bool required = false}) {
    if (value != null && value is! String) {
      throw const FormatException('Invalid news text');
    }
    final text = (value as String?)?.trim() ?? '';
    if (required && text.isEmpty) {
      throw const FormatException('Missing news text');
    }
    return text == 'null' ? '' : text;
  }

  static List<String> paragraphs(String value) {
    if (value.trim().isEmpty) return const [];
    final fragment = html.parseFragment(value);
    for (final element in fragment.querySelectorAll(
      'script,style,iframe,object,embed,template,noscript',
    )) {
      element.remove();
    }
    final output = StringBuffer();
    const blocks = {
      'p',
      'div',
      'li',
      'h1',
      'h2',
      'h3',
      'h4',
      'h5',
      'h6',
      'blockquote',
      'tr',
      'ul',
      'ol',
      'section',
      'article',
    };
    void visit(dom.Node node) {
      if (node is dom.Text) {
        output.write(node.data);
        return;
      }
      if (node is dom.Element) {
        if (node.localName == 'br') {
          output.write('\n');
          return;
        }
        if (blocks.contains(node.localName)) output.write('\n\n');
        if (node.localName == 'li') output.write('• ');
      }
      for (final child in node.nodes) {
        visit(child);
      }
      if (node is dom.Element && blocks.contains(node.localName)) {
        output.write('\n\n');
      }
    }

    visit(fragment);
    return List.unmodifiable(
      output
          .toString()
          .replaceAll('\u00a0', ' ')
          .replaceAll(RegExp(r'[ \t\r\f]+'), ' ')
          .replaceAll(RegExp(r' *\n *'), '\n')
          .split(RegExp(r'\n{2,}'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty),
    );
  }

  static String? _summary(List<String> body) {
    if (body.isEmpty) return null;
    final text = body.first.replaceAll('\n', ' ');
    return text.runes.length <= 220
        ? text
        : '${String.fromCharCodes(text.runes.take(220))}…';
  }

  List<NewsCategory> categories(Object? value) {
    if (value is! List) throw const FormatException('Invalid news categories');
    final ids = <String>{};
    return List.unmodifiable(
      value.map((row) {
        if (row is! Map) throw const FormatException('Invalid news category');
        final id = _id(row['id']).toString();
        if (!ids.add(id)) {
          throw const FormatException('Duplicate news category');
        }
        return NewsCategory(id: id, name: _text(row['name'], required: true));
      }),
    );
  }

  NewsCategory? _category(Map row, Map<String, NewsCategory> categories) {
    final rawId = row['news_category_id'];
    final nested = row['news_category'];
    if (nested != null && nested is! Map) {
      throw const FormatException('Invalid news category');
    }
    final id = rawId == null
        ? (nested is Map ? _id(nested['id']) : null)
        : _id(rawId);
    if (id == null) return null;
    if (nested is Map && _id(nested['id']) != id) {
      throw const FormatException('News category mismatch');
    }
    final known = categories[id.toString()];
    if (known != null) return known;
    if (nested is Map) {
      return NewsCategory(
        id: id.toString(),
        name: _text(nested['name'], required: true),
      );
    }
    // A removed category may leave an ID on an otherwise valid public article.
    return null;
  }

  NewsArticle article(
    Object? value, {
    required bool featured,
    Map<String, NewsCategory> categories = const {},
    List<String>? englishBody,
    List<String>? arabicBody,
  }) {
    if (value is! Map) throw const FormatException('Invalid news article');
    final id = _id(value['id']);
    final dateText = _text(value['publish_date'], required: true);
    final date = DateTime.tryParse(dateText);
    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})(?:$|[T ])',
    ).firstMatch(dateText);
    if (date == null ||
        match == null ||
        date.year != int.parse(match[1]!) ||
        date.month != int.parse(match[2]!) ||
        date.day != int.parse(match[3]!)) {
      throw const FormatException('Invalid publication date');
    }
    return NewsArticle(
      id: id.toString(),
      category: _category(value, categories),
      publishedAt: date,
      title: _text(value['en_title'], required: true),
      arabicTitle: _text(value['ar_title']),
      // Only the featured card displays an excerpt. Parse other bodies on open.
      summary: featured
          ? _summary(englishBody ?? paragraphs(_text(value['en_content'])))
          : null,
      arabicSummary: featured
          ? _summary(arabicBody ?? paragraphs(_text(value['ar_content'])))
          : null,
      image:
          directImageUrl(value['thumbnail_url']) ??
          directImageUrl(value['featured_image_url']) ??
          profileImageUrl(value['thumbnail'], apiBase),
      featured: featured,
    );
  }

  NewsCatalogue catalogue(Object? value, Object? categoryRows) {
    if (value is! List) throw const FormatException('Invalid news listing');
    final available = categories(categoryRows);
    final byId = {for (final category in available) category.id: category};
    final articles = <NewsArticle>[];
    final ids = <String>{};
    for (final row in value) {
      final item = article(row, featured: articles.isEmpty, categories: byId);
      if (!ids.add(item.id)) {
        throw const FormatException('Duplicate news article');
      }
      articles.add(item);
    }
    for (final article in articles) {
      if (article.category case final category?) {
        byId.putIfAbsent(category.id, () => category);
      }
    }
    return NewsCatalogue(articles: articles, categories: byId.values.toList());
  }

  NewsArticleDetail detail(Object? value, String expectedId) {
    if (value is! Map) throw const FormatException('Invalid article');
    final english = paragraphs(_text(value['en_content']));
    final arabic = paragraphs(_text(value['ar_content']));
    final item = article(
      value,
      featured: true,
      englishBody: english,
      arabicBody: arabic,
    );
    if (item.id != expectedId) {
      throw const FormatException('News article mismatch');
    }
    return NewsArticleDetail(
      article: item,
      englishBody: english,
      arabicBody: arabic,
    );
  }
}
