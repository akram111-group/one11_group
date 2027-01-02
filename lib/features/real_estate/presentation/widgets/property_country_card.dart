import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_styles.dart';
import 'property_shared.dart';

class PropertyCountryCard extends StatelessWidget {
  const PropertyCountryCard({
    required this.country,
    required this.onPressed,
    super.key,
  });
  final PropertyCountry country;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    if (country.propertyCount == 0) {
      return Material(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(16.wMin),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: ValueKey('property-country-${country.id}'),
          onTap: onPressed,
          leading: ExcludeSemantics(
            child: Text(country.flag, style: context.titleMedium),
          ),
          title: Text(
            PropertyStyles.label(context, country.name),
            style: PropertyStyles.text(context, AppTypography.propertyCountry),
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
    }
    final prefix = switch (country.id.toLowerCase()) {
      'ae' || 'uae' => 'uae',
      'tr' || 'turkiye' => 'turkiye',
      'it' || 'italy' => 'italy',
      'es' || 'spain' => 'spain',
      _ => 'greece',
    };
    final count = context.l10n.property_count(country.propertyCount);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${country.flag} ${PropertyStyles.label(context, country.name)}',
          style: PropertyStyles.text(context, AppTypography.propertyCountry),
        ),
        Text(
          country.currency.isEmpty
              ? count
              : context.l10n.property_country_summary(
                  count,
                  PropertyStyles.amount(
                    context,
                    country.minimum,
                    country.currency,
                  ),
                ),
          style: PropertyStyles.text(
            context,
            AppTypography.propertySupporting,
            color: PropertyStyles.muted(context),
          ),
        ),
        SizedBox(height: 4.0.hMax),
        if (country.programme.english.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2.0.hMax),
                child: PropertyStyles.icon(
                  context,
                  '${prefix}_eligible',
                  size: 13,
                ),
              ),
              SizedBox(width: 4.0.wMin),
              Expanded(
                child: Text(
                  PropertyStyles.label(context, country.programme),
                  style: PropertyStyles.text(
                    context,
                    AppTypography.propertyProgramme,
                    color: context.colors.gold500,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(12.0.wMin),
      child: SizedBox.square(
        dimension: 64.0.wMin,
        child: PropertyImage(thumbnail: true, image: country.image),
      ),
    );
    return Material(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(16.0.wMin),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('property-country-${country.id}'),
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            10.0.wMin,
            10.0.hMax,
            16.0.wMin,
            10.0.hMax,
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final stacked =
                  bounds.maxWidth < 230 ||
                  MediaQuery.textScalerOf(context).scale(15.5) > 32;
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    image,
                    SizedBox(height: 10.0.hMax),
                    text,
                  ],
                );
              }
              return Row(
                children: [
                  image,
                  SizedBox(width: 14.0.wMin),
                  Expanded(child: text),
                  SizedBox(width: 6.0.wMin),
                  PropertyStyles.icon(
                    context,
                    '${prefix}_chevron',
                    size: 16,
                    directional: true,
                    color: PropertyStyles.muted(context),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
