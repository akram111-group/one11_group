import 'package:injectable/injectable.dart';
import '../../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../domain/entities/news_catalogue.dart';
import '../../../domain/entities/news_article_detail.dart';

/// Figma reference content, not fetched or verified live news.
@lazySingleton
class NewsDesignContent {
  NewsCatalogue read() => NewsCatalogue(
    articles: [
      NewsArticle(
        id: "caribbean-funding",
        country: NewsCountry.unitedStates,
        publishedAt: DateTime.utc(2026, 10, 28),
        title:
            r"Trump administration announces over US$340 million in funding for Caribbean projects",
        arabicTitle:
            "إدارة ترامب تعلن عن تمويل يتجاوز 340 مليون دولار لمشاريع في منطقة الكاريبي",
        image: Uri(scheme: 'asset', path: Assets.icons.png.news.caribbean.path),
        featured: true,
        summary:
            "Allocation covers more than 340 million dollars for regional initiatives, with 175.8 million earmarked for submarine cable programmes.",
        arabicSummary:
            "يشمل التمويل أكثر من 340 مليون دولار للمبادرات الإقليمية، منها 175.8 مليون لبرامج الكابلات البحرية.",
      ),
      NewsArticle(
        id: "canada-election",
        country: NewsCountry.canada,
        publishedAt: DateTime.utc(2026, 10, 27),
        title:
            "Parti Québécois wins Quebec election, pledging a temporary immigration moratorium",
        arabicTitle:
            "الحزب الكيبيكي يفوز بانتخابات كيبيك ويتعهد بوقف مؤقت للهجرة",
        image: Uri(scheme: 'asset', path: Assets.icons.png.news.canada.path),
        featured: false,
      ),
      NewsArticle(
        id: "malta-tax",
        country: NewsCountry.malta,
        publishedAt: DateTime.utc(2026, 10, 27),
        title:
            "Malta announces new individual tax programme from 2027 with a higher minimum",
        arabicTitle:
            "مالطا تعلن عن برنامج ضريبي جديد للأفراد ابتداءً من 2027 بحد أدنى أعلى",
        image: Uri(scheme: 'asset', path: Assets.icons.png.news.maltaTax.path),
        featured: false,
      ),
      NewsArticle(
        id: "uae-visa",
        country: NewsCountry.unitedArabEmirates,
        publishedAt: DateTime.utc(2026, 10, 9),
        title:
            "UAE Ministry of Foreign Affairs to open electronic visa centre in Lebanon",
        arabicTitle:
            "وزارة الخارجية الإماراتية تعتزم افتتاح مركز للتأشيرات الإلكترونية في لبنان",
        image: Uri(scheme: 'asset', path: Assets.icons.png.news.uaeVisa.path),
        featured: false,
      ),
      NewsArticle(
        id: "malta-residency",
        country: NewsCountry.malta,
        publishedAt: DateTime.utc(2026, 10, 2),
        title: "Malta residency programme updates property thresholds for 2027",
        arabicTitle: "برنامج الإقامة في مالطا يحدّث الحدود العقارية لعام 2027",
        image: Uri(
          scheme: 'asset',
          path: Assets.icons.png.news.maltaResidency.path,
        ),
        featured: false,
      ),
    ],
  );

  /// Only the featured article has body copy in the supplied detail frame.
  NewsArticleDetail detail(NewsArticle article) => NewsArticleDetail(
    article: article,
    readingMinutes: article.id == 'caribbean-funding' ? 3 : null,
    paragraphs: article.id == 'caribbean-funding'
        ? const [
            NewsParagraph(
              english:
                  'Allocation covers more than 340 million dollars for regional initiatives, with 175.8 million earmarked for submarine cable programmes.',
              arabic:
                  'يشمل التمويل أكثر من 340 مليون دولار للمبادرات الإقليمية، منها 175.8 مليون لبرامج الكابلات البحرية.',
            ),
            NewsParagraph(
              english:
                  'Under the proposed plan, all economic migrants holding permanent residence will be brought in from among temporary residents already present in the country. The investor immigrant programme remains suspended, with a 200,000-dollar non-refundable contribution and a French-language requirement proposed first.',
              arabic:
                  'بموجب الخطة المقترحة، سيُختار جميع المهاجرين الاقتصاديين الحاصلين على الإقامة الدائمة من بين المقيمين المؤقتين الموجودين بالفعل في البلاد. ولا يزال برنامج المستثمر المهاجر معلقًا، مع اقتراح مساهمة غير قابلة للاسترداد بقيمة 200 ألف دولار واشتراط إجادة اللغة الفرنسية أولًا.',
            ),
            NewsParagraph(
              english:
                  'As a minority government, the party will need the support of other parties to pass the legislation. 111 Group will update clients as the timetable becomes clear.',
              arabic:
                  'بصفتها حكومة أقلية، سيحتاج الحزب إلى دعم الأحزاب الأخرى لتمرير التشريع. وستوافي مجموعة 111 العملاء بالمستجدات عندما يتضح الجدول الزمني.',
            ),
          ]
        : const [],
  );
}
