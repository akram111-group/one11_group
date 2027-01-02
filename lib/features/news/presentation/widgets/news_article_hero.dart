import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/news_catalogue.dart';
import 'news_article_card.dart';

class NewsArticleHero extends StatelessWidget {
  const NewsArticleHero({
    required this.article,
    required this.onBack,
    required this.onShare,
    super.key,
  });
  final NewsArticle article;
  final VoidCallback onBack;
  final ValueChanged<BuildContext>? onShare;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      AspectRatio(
        aspectRatio: 366.86 / 275.378,
        child: NewsArticleImage(article: article),
      ),
      // Some live thumbnails have white text behind the system clock.
      if (MediaQuery.viewPaddingOf(context).top > 0 &&
          MediaQuery.sizeOf(context).width <= 480)
        Positioned(
          left: 0,
          top: 0,
          right: 0,
          height: MediaQuery.viewPaddingOf(context).top + 16,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.colors.blackAlpha60,
                    context.colors.blackAlpha40,
                    context.colors.blackAlpha0,
                  ],
                  stops: const [0, .55, 1],
                ),
              ),
            ),
          ),
        ),
      Positioned(
        top: MediaQuery.viewPaddingOf(context).top + 4.0.hMax,
        left: 16.0.wMin,
        right: 16.0.wMin,
        child: Row(
          children: [
            NewsArticleAction(
              key: const ValueKey('news-article-back'),
              asset: Assets.icons.svg.news.articleBack,
              label: context.l10n.news_back,
              onPressed: onBack,
              directional: true,
            ),
            const Spacer(),
            Builder(
              builder: (anchor) => NewsArticleAction(
                key: const ValueKey('news-article-share'),
                asset: Assets.icons.svg.news.share,
                label: context.l10n.news_share,
                onPressed: onShare == null ? null : () => onShare!(anchor),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class NewsArticleAction extends StatelessWidget {
  const NewsArticleAction({
    required this.asset,
    required this.label,
    required this.onPressed,
    this.directional = false,
    super.key,
  });
  final SvgGenImage asset;
  final String label;
  final VoidCallback? onPressed;
  final bool directional;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    padding: EdgeInsets.all(4.0.wMin),
    icon: Container(
      width: 40.0.wMin,
      height: 40.0.wMin,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.white,
      ),
      child: BaseSvgIcon(
        asset: asset,
        sourceSize: const Size.square(18.6697),
        size: 20,
        mirrorInRtl: directional,
      ),
    ),
  );
}
