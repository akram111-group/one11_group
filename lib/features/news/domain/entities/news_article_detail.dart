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
    List<String> englishBody = const [],
    List<String> arabicBody = const [],
  }) : paragraphs = List.unmodifiable(paragraphs),
       englishBody = List.unmodifiable(englishBody),
       arabicBody = List.unmodifiable(arabicBody);
  final NewsArticle article;
  final List<NewsParagraph> paragraphs;
  final int? readingMinutes;
  final Uri? canonicalUrl;
  final List<String> englishBody, arabicBody;
  List<String> body(bool rtl) => englishBody.isNotEmpty || arabicBody.isNotEmpty
      ? (rtl && arabicBody.isNotEmpty ? arabicBody : englishBody)
      : paragraphs.map((p) => p.label(rtl)).toList(growable: false);
}
