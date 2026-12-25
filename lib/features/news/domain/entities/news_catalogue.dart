enum NewsCountry { unitedStates, canada, malta, unitedArabEmirates }

class NewsCategory {
  const NewsCategory({
    required this.id,
    required this.name,
    this.arabicName = '',
    this.designCountry,
  });
  final String id, name, arabicName;
  final NewsCountry? designCountry;
  String label(bool rtl) => rtl && arabicName.isNotEmpty ? arabicName : name;
}

class NewsArticle {
  const NewsArticle({
    required this.id,
    this.country,
    this.category,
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
  final NewsCountry? country;
  final NewsCategory? category;
  String? get categoryId => category?.id ?? country?.name;
  final DateTime publishedAt;
  final Uri? image;
  final bool featured;
  String localizedTitle(bool rtl) =>
      rtl && arabicTitle.trim().isNotEmpty ? arabicTitle : title;
  String? localizedSummary(bool rtl) =>
      rtl && (arabicSummary?.trim().isNotEmpty ?? false)
      ? arabicSummary
      : summary;
}

class NewsCatalogue {
  NewsCatalogue({
    required List<NewsArticle> articles,
    List<NewsCategory>? categories,
  }) : articles = List.unmodifiable(articles),
       categories = List.unmodifiable(
         categories ??
             [
               for (final country in NewsCountry.values)
                 NewsCategory(
                   id: country.name,
                   name: country.name,
                   designCountry: country,
                 ),
             ],
       );
  final List<NewsArticle> articles;
  final List<NewsCategory> categories;
}
