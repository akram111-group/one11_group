import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/news_catalogue.dart';

abstract final class NewsStyles {
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static String country(BuildContext context, NewsCountry? country) =>
      switch (country) {
        null => context.l10n.news_all,
        NewsCountry.unitedStates => context.l10n.news_country_us,
        NewsCountry.canada => context.l10n.news_country_canada,
        NewsCountry.malta => context.l10n.news_country_malta,
        NewsCountry.unitedArabEmirates => context.l10n.news_country_uae,
      };
  static String metadata(BuildContext context, NewsArticle article) {
    return '${flag(article.country)} ${country(context, article.country)} · ${date(context, article)}';
  }

  static String date(BuildContext context, NewsArticle article) => DateFormat(
    'd MMM yyyy',
    Localizations.localeOf(context).languageCode,
  ).format(article.publishedAt);
  static String flag(NewsCountry country) => switch (country) {
    NewsCountry.unitedStates => '🇺🇸',
    NewsCountry.canada => '🇨🇦',
    NewsCountry.malta => '🇲🇹',
    NewsCountry.unitedArabEmirates => '🇦🇪',
  };
  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 16,
    bool back = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: Size.square(back ? 18.6697 : 14.9358),
    size: size,
    mirrorInRtl: true,
    color: back
        ? context.colors.onSurface
        : context.colors.accountSupportingText,
  );
  static SvgGenImage chevron(NewsArticle article) => switch (article.id) {
    'canada-election' => Assets.icons.svg.news.canadaChevron,
    'malta-tax' => Assets.icons.svg.news.maltaTaxChevron,
    'uae-visa' => Assets.icons.svg.news.uaeVisaChevron,
    _ => Assets.icons.svg.news.maltaResidencyChevron,
  };
}
