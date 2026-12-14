enum NewsCountry { unitedStates, canada, malta, unitedArabEmirates }

class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.country,
    required this.publishedAt,
    required this.title,
    required this.arabicTitle,
    required this.image,
    this.summary,
    this.arabicSummary,
    this.featured = false,
  });
  final String id, title, arabicTitle;
  final String? summary, arabicSummary;
  final NewsCountry country;
  final DateTime publishedAt;
  final Uri image;
  final bool featured;
  String localizedTitle(bool rtl) => rtl ? arabicTitle : title;
  String? localizedSummary(bool rtl) => rtl ? arabicSummary : summary;
}

class NewsCatalogue {
  NewsCatalogue({required List<NewsArticle> articles})
    : articles = List.unmodifiable(articles);
  final List<NewsArticle> articles;
}
