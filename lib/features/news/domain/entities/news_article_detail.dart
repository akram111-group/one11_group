import 'news_catalogue.dart';

class NewsParagraph {
  const NewsParagraph({required this.english, required this.arabic});
  final String english, arabic;
  String label(bool rtl) => rtl ? arabic : english;
}

class NewsArticleDetail {
  NewsArticleDetail({
    required this.article,
    List<NewsParagraph> paragraphs = const [],
    this.readingMinutes,
    this.canonicalUrl,
  }) : paragraphs = List.unmodifiable(paragraphs);
  final NewsArticle article;
  final List<NewsParagraph> paragraphs;
  final int? readingMinutes;
  final Uri? canonicalUrl;
}
