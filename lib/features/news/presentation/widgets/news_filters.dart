import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/news_catalogue.dart';
import 'news_styles.dart';

class NewsFilters extends StatelessWidget {
  const NewsFilters({
    required this.selected,
    required this.categories,
    required this.onSelected,
    super.key,
  });
  final String? selected;
  final List<NewsCategory> categories;
  final ValueChanged<String?> onSelected;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const ValueKey('news-filters'),
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 20.0.wMin),
    child: Row(
      children: [
        for (final country in <NewsCategory?>[null, ...categories]) ...[
          if (country != null) SizedBox(width: 8.0.wMin),
          Semantics(
            label: country == null
                ? context.l10n.news_all
                : NewsStyles.category(context, country),
            selected: selected == country?.id,
            button: true,
            excludeSemantics: true,
            onTap: () => onSelected(country?.id),
            child: InkWell(
              key: ValueKey('news-filter-${country?.id ?? 'all'}'),
              onTap: () => onSelected(country?.id),
              borderRadius: BorderRadius.circular(999.0.r),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Container(
                    constraints: BoxConstraints(minHeight: 36.0.hMax),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.0.wMin,
                      vertical: 8.0.hMax,
                    ),
                    decoration: BoxDecoration(
                      color: selected == country?.id
                          ? context.colors.gold500
                          : context.colors.accountCardSurface,
                      borderRadius: BorderRadius.circular(999.0.r),
                    ),
                    child: Text(
                      country == null
                          ? context.l10n.news_all
                          : NewsStyles.category(context, country),
                      style: NewsStyles.text(
                        context,
                        AppTypography.newsFilter,
                        color: selected == country?.id
                            ? context.colors.brown950
                            : context.colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
