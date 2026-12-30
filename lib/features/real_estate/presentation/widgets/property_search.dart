import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../data/datasources/local/property_country_directory.dart';
import '../../domain/entities/property.dart';
import 'property_styles.dart';

class PropertySearch extends StatelessWidget {
  const PropertySearch({required this.onPressed, super.key});
  final VoidCallback onPressed;

  static Future<String?> choose(
    BuildContext context,
    List<PropertyCountry> available,
  ) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final choices = PropertyCountryDirectory.choices(available)
      ..sort((a, b) => a.name.label(rtl).compareTo(b.name.label(rtl)));
    return BaseSheet.show<String>(
      context,
      useRootNavigator: true,
      scrollable: false,
      builder: (context) => SearchableOptionList<PropertyCountry>(
        key: const ValueKey('property-country-picker'),
        items: choices,
        searchTerms: PropertyCountryDirectory.searchTerms,
        header: Semantics(
          header: true,
          child: Text(
            context.l10n.property_browse,
            style: PropertyStyles.text(
              context,
              AppTypography.accountDetailsTitle,
            ),
          ),
        ),
        itemBuilder: (context, country) => ListTile(
          key: ValueKey('property-choice-${country.id}'),
          leading: ExcludeSemantics(
            child: Text(
              country.flag,
              style: PropertyStyles.text(context, AppTypography.visaFlag),
            ),
          ),
          title: Text(PropertyStyles.label(context, country.name)),
          subtitle: country.propertyCount > 0
              ? Text(context.l10n.property_count(country.propertyCount))
              : null,
          onTap: () => Navigator.of(context).pop(country.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.accountCardSurface,
    borderRadius: BorderRadius.circular(14.0.wMin),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: const ValueKey('property-search'),
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 56.0.hMax),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 16.0.wMin,
            vertical: 14.0.hMax,
          ),
          child: Row(
            children: [
              PropertyStyles.icon(
                context,
                'search',
                color: PropertyStyles.muted(context),
              ),
              SizedBox(width: 12.0.wMin),
              Expanded(
                child: Text(
                  context.l10n.property_search,
                  style: PropertyStyles.text(
                    context,
                    AppTypography.servicesSearch,
                    color: PropertyStyles.muted(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
