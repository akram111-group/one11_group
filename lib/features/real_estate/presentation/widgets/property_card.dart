import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_styles.dart';
import 'property_shared.dart';

class PropertyCard extends StatelessWidget {
  const PropertyCard({
    required this.property,
    required this.onOpen,
    required this.saved,
    required this.onSave,
    super.key,
  });
  final Property property;
  final VoidCallback onOpen;
  final VoidCallback? onSave;
  final bool saved;
  @override
  Widget build(BuildContext context) {
    final p = property, prefix = PropertyStyles.prefix(p);
    return Material(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(22.0.wMin),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              InkWell(
                key: ValueKey('property-open-${p.id}'),
                onTap: onOpen,
                child: AspectRatio(
                  aspectRatio: 322.053 / 201.633,
                  child: PropertyImage(
                    thumbnail: true,
                    image: p.images.firstOrNull ?? Uri(),
                  ),
                ),
              ),
              if (p.residencyEligible)
                PositionedDirectional(
                  start: 12.0.wMin,
                  top: 12.0.hMax,
                  end: 64.0.wMin,
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.0.wMin,
                        vertical: 4.0.hMax,
                      ),
                      decoration: BoxDecoration(
                        color: context.colors.white,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PropertyStyles.icon(
                            context,
                            '${prefix}_eligible',
                            size: 13,
                          ),
                          SizedBox(width: 4.0.wMin),
                          Flexible(
                            child: Text(
                              context.l10n.property_eligible,
                              style: PropertyStyles.text(
                                context,
                                AppTypography.propertyBadge,
                                color: context.colors.ink900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                end: 4.0.wMin,
                top: 4.0.hMax,
                child: PropertyAction(
                  key: ValueKey('property-save-${p.id}'),
                  icon: '${prefix}_save',
                  label: saved
                      ? context.l10n.property_unsave
                      : context.l10n.property_save,
                  onPressed: onSave,
                  white: true,
                  selected: saved,
                  size: 18,
                  visualSize: 36,
                ),
              ),
              PositionedDirectional(
                end: 12.0.wMin,
                bottom: 12.0.hMax,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.0.wMin,
                    vertical: 4.0.hMax,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.white,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PropertyStyles.icon(
                        context,
                        '${prefix}_photos',
                        size: 13,
                      ),
                      SizedBox(width: 4.0.wMin),
                      Text(
                        PropertyStyles.number(context, p.sourcePhotoCount),
                        style: PropertyStyles.text(
                          context,
                          AppTypography.propertyBadge,
                          color: context.colors.ink900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          InkWell(
            key: ValueKey('property-info-${p.id}'),
            onTap: onOpen,
            child: Padding(
              padding: EdgeInsets.all(16.0.wMin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final price = Text(
                        PropertyStyles.price(context, p),
                        style: PropertyStyles.text(
                          context,
                          AppTypography.propertyCardPrice,
                        ),
                      );
                      final status = Text(
                        PropertyStyles.status(context, p.status),
                        style: PropertyStyles.text(
                          context,
                          AppTypography.propertyDisclaimer.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          color: context.colors.accountSupportingText,
                        ),
                      );
                      return bounds.maxWidth < 260 ||
                              MediaQuery.textScalerOf(context).scale(19) > 28
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                price,
                                SizedBox(height: 6.0.hMax),
                                status,
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: price),
                                SizedBox(width: 8.0.wMin),
                                status,
                              ],
                            );
                    },
                  ),
                  SizedBox(height: 12.0.hMax),
                  Text(
                    PropertyStyles.label(context, p.title),
                    style: PropertyStyles.text(
                      context,
                      AppTypography.propertyCardTitle,
                    ),
                  ),
                  SizedBox(height: 4.0.hMax),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PropertyStyles.icon(
                        context,
                        '${prefix}_location',
                        size: 13,
                        color: context.colors.accountSupportingText,
                      ),
                      SizedBox(width: 4.0.wMin),
                      Expanded(
                        child: Text(
                          PropertyStyles.label(context, p.location),
                          style: PropertyStyles.text(
                            context,
                            AppTypography.propertySupporting,
                            color: context.colors.accountSupportingText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 12.0.hMax, bottom: 12.0.hMax),
                    child: Divider(height: 1, color: context.colors.outline),
                  ),
                  Wrap(
                    spacing: 16.0.wMin,
                    runSpacing: 8.0.hMax,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _metric(
                        context,
                        '${prefix}_bed',
                        context.l10n.property_beds(
                          PropertyStyles.number(context, p.bedrooms),
                        ),
                      ),
                      _metric(
                        context,
                        '${prefix}_bath',
                        context.l10n.property_baths(
                          PropertyStyles.number(context, p.bathrooms),
                        ),
                      ),
                      _metric(
                        context,
                        '${prefix}_area',
                        context.l10n.property_area(
                          PropertyStyles.number(context, p.area),
                        ),
                      ),
                      Text(
                        p.type == PropertyType.other
                            ? p.typeLabel
                            : PropertyStyles.type(context, p.type),
                        style: PropertyStyles.text(
                          context,
                          AppTypography.propertyDisclaimer,
                          color: context.colors.accountSupportingText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, String icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PropertyStyles.icon(
        context,
        icon,
        size: 16,
        color: context.colors.accountSupportingText,
      ),
      SizedBox(width: 6.0.wMin),
      Flexible(
        child: Text(
          label,
          style: PropertyStyles.text(context, AppTypography.propertyMetric),
        ),
      ),
    ],
  );
}
