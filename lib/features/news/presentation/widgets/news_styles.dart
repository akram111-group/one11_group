import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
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
    return [
      articleCategory(context, article),
      date(context, article),
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  static String category(BuildContext context, NewsCategory value) =>
      value.designCountry != null
      ? country(context, value.designCountry)
      : value.label(Directionality.of(context) == TextDirection.rtl);
  static String articleCategory(BuildContext context, NewsArticle article) {
    if (article.category case final value?) return category(context, value);
    if (article.country == null) return '';
    return '${flag(article.country)} ${country(context, article.country)}';
  }

  static String date(BuildContext context, NewsArticle article) => DateFormat(
    'd MMM yyyy',
    Localizations.localeOf(context).languageCode,
  ).format(article.publishedAt);
  static String flag(NewsCountry? country) => switch (country) {
    null => '',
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
