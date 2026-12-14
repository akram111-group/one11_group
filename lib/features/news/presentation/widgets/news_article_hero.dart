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
    required this.onSave,
    required this.onShare,
    required this.saved,
    super.key,
  });
  final NewsArticle article;
  final VoidCallback onBack;
  final VoidCallback? onSave;
  final ValueChanged<BuildContext>? onShare;
  final bool saved;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      AspectRatio(
        aspectRatio: 366.86 / 275.378,
        child: NewsArticleImage(article: article),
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
            NewsArticleAction(
              key: const ValueKey('news-article-save'),
              asset: Assets.icons.svg.news.save,
              label: saved ? context.l10n.news_unsave : context.l10n.news_save,
              saved: saved,
              onPressed: onSave,
            ),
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
    this.saved = false,
    super.key,
  });
  final SvgGenImage asset;
  final String label;
  final VoidCallback? onPressed;
  final bool directional, saved;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: asset.path == Assets.icons.svg.news.save.path ? saved : null,
    child: IconButton(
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
          color: saved ? context.colors.gold500 : context.colors.white,
        ),
        child: BaseSvgIcon(
          asset: asset,
          sourceSize: const Size.square(18.6697),
          size: 20,
          mirrorInRtl: directional,
        ),
      ),
    ),
  );
}
