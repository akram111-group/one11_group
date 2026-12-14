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
    required this.onSelected,
    super.key,
  });
  final NewsCountry? selected;
  final ValueChanged<NewsCountry?> onSelected;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const ValueKey('news-filters'),
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 20.0.wMin),
    child: Row(
      children: [
        for (final country in <NewsCountry?>[null, ...NewsCountry.values]) ...[
          if (country != null) SizedBox(width: 8.0.wMin),
          Semantics(
            label: NewsStyles.country(context, country),
            selected: selected == country,
            button: true,
            excludeSemantics: true,
            onTap: () => onSelected(country),
            child: InkWell(
              key: ValueKey('news-filter-${country?.name ?? 'all'}'),
              onTap: () => onSelected(country),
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
                      color: selected == country
                          ? context.colors.gold500
                          : context.colors.accountCardSurface,
                      borderRadius: BorderRadius.circular(999.0.r),
                    ),
                    child: Text(
                      NewsStyles.country(context, country),
                      style: NewsStyles.text(
                        context,
                        AppTypography.newsFilter,
                        color: selected == country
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
