import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_styles.dart';

class PropertyFilters extends StatelessWidget {
  const PropertyFilters({
    required this.selected,
    required this.onChanged,
    super.key,
  });
  final PropertyFilter selected;
  final ValueChanged<PropertyFilter> onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 24.0.wMin),
    child: Row(
      children: [
        for (final filter in PropertyFilter.values)
          Padding(
            padding: EdgeInsetsDirectional.only(end: 8.0.wMin),
            child: Semantics(
              selected: selected == filter,
              button: true,
              child: InkWell(
                key: ValueKey('property-filter-${filter.name}'),
                onTap: () => onChanged(filter),
                borderRadius: BorderRadius.circular(100),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.0.wMin,
                        vertical: 8.0.hMax,
                      ),
                      decoration: BoxDecoration(
                        color: selected == filter
                            ? context.colors.gold500
                            : context.colors.accountCardSurface,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        PropertyStyles.filter(context, filter),
                        style: PropertyStyles.text(
                          context,
                          AppTypography.propertyFilter,
                          color: selected == filter
                              ? context.colors.brown950
                              : context.colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
  static Future<PropertyFilter?> show(
    BuildContext context,
    PropertyFilter selected,
  ) => BaseSheet.show<PropertyFilter>(
    context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.property_filters,
          style: PropertyStyles.text(context, AppTypography.propertySection),
        ),
        for (final filter in PropertyFilter.values)
          ListTile(
            key: ValueKey('property-sheet-filter-${filter.name}'),
            title: Text(PropertyStyles.filter(context, filter)),
            selected: selected == filter,
            trailing: selected == filter ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(sheet).pop(filter),
          ),
      ],
    ),
  );
}
