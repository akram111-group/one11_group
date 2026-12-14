import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/news_article_detail.dart';
import 'news_styles.dart';

class NewsArticleBody extends StatelessWidget {
  const NewsArticleBody({
    required this.detail,
    required this.onAdvisor,
    super.key,
  });
  final NewsArticleDetail detail;
  final VoidCallback? onAdvisor;
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final article = detail.article;
    return Padding(
      padding: EdgeInsets.fromLTRB(24.0.wMin, 20.0.hMax, 24.0.wMin, 48.0.hMax),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8.0.wMin,
            runSpacing: 8.0.hMax,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.0.wMin,
                  vertical: 4.0.hMax,
                ),
                decoration: BoxDecoration(
                  color: context.colors.accountCardSurface,
                  borderRadius: BorderRadius.circular(999.0.r),
                ),
                child: Text(
                  '${NewsStyles.flag(article.country)} ${NewsStyles.country(context, article.country)}',
                  style: NewsStyles.text(
                    context,
                    AppTypography.newsArticleCountry,
                  ),
                ),
              ),
              if (detail.readingMinutes case final minutes?)
                Text.rich(
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: BaseSvgIcon(
                          asset: Assets.icons.svg.news.readingTime,
                          sourceSize: const Size.square(12.1353),
                          size: 13,
                          color: context.colors.accountSupportingText,
                        ),
                      ),
                      WidgetSpan(child: SizedBox(width: 4.0.wMin)),
                      TextSpan(
                        text: context.l10n.news_reading_time(
                          minutes.toString(),
                        ),
                      ),
                    ],
                  ),
                  style: NewsStyles.text(
                    context,
                    AppTypography.newsReadingTime,
                    color: context.colors.accountSupportingText,
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.0.hMax),
          Semantics(
            header: true,
            child: Text(
              article.localizedTitle(rtl),
              style: NewsStyles.text(context, AppTypography.newsArticleTitle),
            ),
          ),
          SizedBox(height: 8.0.hMax),
          Text(
            context.l10n.news_update(NewsStyles.date(context, article)),
            style: NewsStyles.text(
              context,
              AppTypography.newsArticleMetadata,
              color: context.colors.accountSupportingText,
            ),
          ),
          if (detail.paragraphs.isNotEmpty) ...[
            SizedBox(height: 20.0.hMax),
            for (var index = 0; index < detail.paragraphs.length; index++) ...[
              if (index > 0) SizedBox(height: 16.0.hMax),
              Text(
                detail.paragraphs[index].label(rtl),
                key: ValueKey('news-article-paragraph-$index'),
                style: NewsStyles.text(
                  context,
                  AppTypography.newsArticleBody,
                  color: context.colors.secondaryText,
                ),
              ),
            ],
          ],
          SizedBox(height: 32.0.hMax),
          ElevatedButton(
            key: const ValueKey('news-article-advisor'),
            onPressed: onAdvisor,
            style: ElevatedButton.styleFrom(
              minimumSize: Size(0, 56.0.hMax),
              padding: EdgeInsets.symmetric(
                horizontal: 24.0.wMin,
                vertical: 16.0.hMax,
              ),
              backgroundColor: context.colors.gold500,
              foregroundColor: context.colors.brown950,
              textStyle: NewsStyles.text(
                context,
                AppTypography.newsAdvisor,
                color: context.colors.brown950,
              ),
            ),
            child: Row(
              children: [
                Expanded(child: Text(context.l10n.news_advisor)),
                SizedBox(width: 12.0.wMin),
                BaseSvgIcon(
                  asset: Assets.icons.svg.news.advisorArrow,
                  sourceSize: const Size.square(16.8027),
                  size: 18,
                  mirrorInRtl: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
