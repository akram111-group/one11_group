import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/news_catalogue.dart';
import 'news_styles.dart';

class NewsArticleCard extends StatelessWidget {
  const NewsArticleCard({
    required this.article,
    required this.onSelected,
    super.key,
  });
  final NewsArticle article;
  final VoidCallback onSelected;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final title = article.localizedTitle(rtl);
      final summary = article.localizedSummary(rtl);
      final style = NewsStyles.text(
        context,
        article.featured
            ? AppTypography.newsFeaturedTitle
            : AppTypography.newsCardTitle,
      );
      final standard =
          bounds.maxWidth >= 300 &&
          MediaQuery.textScalerOf(context).scale(style.fontSize!) <= 20;
      final metadata = Text(
        NewsStyles.metadata(context, article),
        style: NewsStyles.text(
          context,
          article.featured
              ? AppTypography.newsFeaturedMetadata
              : AppTypography.newsMetadata,
          color: context.colors.accountSupportingText,
        ),
      );
      final heading = Text(
        title,
        maxLines: standard ? 3 : null,
        overflow: standard ? TextOverflow.clip : null,
        style: style,
      );
      final thumbnail = ClipRRect(
        borderRadius: BorderRadius.circular(12.0.r),
        child: SizedBox.square(
          dimension: 84.0.wMin,
          child: NewsArticleImage(article: article, thumbnailSize: 84.0.wMin),
        ),
      );
      return Semantics(
        button: true,
        label:
            '${NewsStyles.metadata(context, article)}. $title${summary == null ? '' : '. $summary'}',
        onTap: onSelected,
        excludeSemantics: true,
        child: Material(
          color: context.colors.accountCardSurface,
          borderRadius: BorderRadius.circular(
            (article.featured ? 22.0 : 16.0).r,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('news-article-${article.id}'),
            onTap: onSelected,
            child: article.featured
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AspectRatio(
                        aspectRatio: 329.521 / 185.764,
                        child: NewsArticleImage(article: article),
                      ),
                      Padding(
                        padding: EdgeInsets.all(16.0.wMin),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            metadata,
                            SizedBox(height: 6.0.hMax),
                            heading,
                            if (summary != null) ...[
                              SizedBox(height: 6.0.hMax),
                              Text(
                                summary,
                                maxLines: standard ? 2 : null,
                                overflow: standard ? TextOverflow.clip : null,
                                style: NewsStyles.text(
                                  context,
                                  AppTypography.newsSummary,
                                  color: context.colors.accountSupportingText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  )
                : Padding(
                    padding: EdgeInsets.all(12.0.wMin),
                    child: standard
                        ? Row(
                            children: [
                              thumbnail,
                              SizedBox(width: 14.0.wMin),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    metadata,
                                    SizedBox(height: 4.0.hMax),
                                    heading,
                                  ],
                                ),
                              ),
                              SizedBox(width: 14.0.wMin),
                              NewsStyles.icon(
                                context,
                                NewsStyles.chevron(article),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  thumbnail,
                                  const Spacer(),
                                  NewsStyles.icon(
                                    context,
                                    NewsStyles.chevron(article),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12.0.hMax),
                              metadata,
                              SizedBox(height: 4.0.hMax),
                              heading,
                            ],
                          ),
                  ),
          ),
        ),
      );
    },
  );
}

class NewsArticleImage extends StatelessWidget {
  const NewsArticleImage({
    required this.article,
    this.thumbnailSize,
    super.key,
  });
  final double? thumbnailSize;
  final NewsArticle article;
  @override
  Widget build(BuildContext context) {
    Widget fallback() => ColoredBox(
      color: context.colors.accountCardSurface,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: context.colors.accountSupportingText,
        ),
      ),
    );
    final uri = article.image;
    if (uri == null) return fallback();
    if (uri.scheme == 'asset') {
      return Image.asset(
        uri.path,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    return BaseNetworkImage(
      url: uri.toString(),
      thumbnail: thumbnailSize != null,
      width: thumbnailSize,
      height: thumbnailSize,
      errorBuilder: (_) => fallback(),
    );
  }
}
