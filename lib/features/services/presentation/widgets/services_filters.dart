import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/service_catalogue.dart';
import 'services_styles.dart';

class ServicesFilters extends StatelessWidget {
  const ServicesFilters({
    required this.selected,
    required this.categories,
    required this.onSelected,
    super.key,
  });
  final ServiceCategory? selected;
  final List<ServiceCategory> categories;
  final ValueChanged<ServiceCategory?> onSelected;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const ValueKey('services-filters'),
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 20.0.wMin),
    child: Row(
      children: [
        for (final category in <ServiceCategory?>[null, ...categories]) ...[
          if (category != null) SizedBox(width: 8.0.wMin),
          Semantics(
            button: true,
            selected: selected == category,
            label: ServicesStyles.category(context, category),
            excludeSemantics: true,
            onTap: () => onSelected(category),
            child: InkWell(
              key: ValueKey('services-filter-${category?.id ?? 'all'}'),
              onTap: () => onSelected(category),
              borderRadius: BorderRadius.circular(999.0.r),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Container(
                    constraints: BoxConstraints(minHeight: 36.0.hMax),
                    decoration: BoxDecoration(
                      color: selected == category
                          ? context.colors.gold500
                          : context.colors.accountCardSurface,
                      borderRadius: BorderRadius.circular(999.0.r),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.0.wMin,
                      vertical: 8.0.hMax,
                    ),
                    child: Text(
                      ServicesStyles.category(context, category),
                      style: ServicesStyles.text(
                        context,
                        AppTypography.servicesFilter,
                        color: selected == category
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
