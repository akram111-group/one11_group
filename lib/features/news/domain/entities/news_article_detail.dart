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
  // Use an explicit duration when available. Otherwise estimate from the
  // displayed language, including its English fallback, at 200 words/minute.
  int? readingMinutesFor(bool rtl) {
    if (readingMinutes != null) return readingMinutes;
    return rtl ? _arabicMinutes : _englishMinutes;
  }

  late final int? _englishMinutes = _estimate(body(false));
  late final int? _arabicMinutes = _estimate(body(true));

  static int? _estimate(List<String> paragraphs) {
    final word = RegExp(r'\S+');
    final count = paragraphs.fold<int>(
      0,
      (total, line) => total + word.allMatches(line).length,
    );
    return count == 0 ? null : (count / 200).ceil();
  }

  List<String> body(bool rtl) => englishBody.isNotEmpty || arabicBody.isNotEmpty
      ? (rtl && arabicBody.isNotEmpty ? arabicBody : englishBody)
      : paragraphs.map((p) => p.label(rtl)).toList(growable: false);
}
