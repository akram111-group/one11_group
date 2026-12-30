import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_styles.dart';

class PropertyDetailBody extends StatelessWidget {
  const PropertyDetailBody({
    required this.detail,
    required this.onMap,
    required this.onAdviser,
    super.key,
  });
  final PropertyDetail detail;
  final VoidCallback onMap, onAdviser;
  @override
  Widget build(BuildContext context) {
    final p = detail.property;
    final location = PropertyStyles.label(context, p.location);
    final country = PropertyStyles.label(context, detail.country.name);
    return Padding(
      padding: EdgeInsets.fromLTRB(24.0.wMin, 20.0.hMax, 24.0.wMin, 24.0.hMax),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12.0.wMin,
            runSpacing: 8.0.hMax,
            children: [
              PropertyStyles.priceLabel(
                context,
                p,
                AppTypography.propertyPrice,
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 12.0.wMin,
                  vertical: 6.0.hMax,
                ),
                decoration: BoxDecoration(
                  color: context.colors.accountCardSurface,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  PropertyStyles.status(context, p.status),
                  style: PropertyStyles.text(
                    context,
                    AppTypography.propertyDisclaimer.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.0.hMax),
          Text(
            PropertyStyles.label(context, p.title),
            style: PropertyStyles.text(
              context,
              AppTypography.propertyDetailTitle,
            ),
          ),
          SizedBox(height: 6.0.hMax),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PropertyStyles.icon(
                context,
                'detail_location',
                size: 15,
                color: PropertyStyles.muted(context),
              ),
              SizedBox(width: 6.0.wMin),
              Expanded(
                child: Text(
                  location == country || country.isEmpty
                      ? location
                      : [location, country]
                            .where((part) => part.isNotEmpty)
                            .join(
                              Directionality.of(context) == TextDirection.rtl
                                  ? '، '
                                  : ', ',
                            ),
                  style: PropertyStyles.text(
                    context,
                    AppTypography.propertySupporting.copyWith(
                      fontSize: AppTypography.propertyFilter.fontSize,
                    ),
                    color: PropertyStyles.muted(context),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(top: 20.0.hMax, bottom: 16.0.hMax),
            child: Divider(height: 1, color: context.colors.outline),
          ),
          _metrics(context, p),
          Padding(
            padding: EdgeInsets.only(top: 16.0.hMax, bottom: 12.0.hMax),
            child: Divider(height: 1, color: context.colors.outline),
          ),
          if (p.eligibility != null)
            Container(
              decoration: BoxDecoration(
                color: context.colors.homeSelectedSurface,
                borderRadius: BorderRadius.circular(16.0.wMin),
              ),
              padding: EdgeInsets.all(16.0.wMin),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PropertyStyles.icon(
                    context,
                    'detail_eligible',
                    size: 24,
                    color: context.colors.onSurface,
                  ),
                  SizedBox(width: 12.0.wMin),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${context.l10n.property_eligible}. ',
                            style: PropertyStyles.text(
                              context,
                              AppTypography.propertySupporting.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextSpan(
                            text: PropertyStyles.label(context, p.eligibility!),
                            style: PropertyStyles.text(
                              context,
                              AppTypography.propertySupporting,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (p.description != null) ...[
            SizedBox(height: 20.0.hMax),
            _panel(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.property_about,
                    style: PropertyStyles.text(
                      context,
                      AppTypography.propertySection,
                    ),
                  ),
                  SizedBox(height: 8.0.hMax),
                  Text(
                    PropertyStyles.label(context, p.description!),
                    style: PropertyStyles.text(
                      context,
                      AppTypography.propertyBody,
                      color: context.colors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 12.0.hMax),
          _panel(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.property_details,
                  style: PropertyStyles.text(
                    context,
                    AppTypography.propertySection,
                  ),
                ),
                SizedBox(height: 4.0.hMax),
                _facts(context, p),
              ],
            ),
          ),
          SizedBox(height: 12.0.hMax),
          _map(context, p),
          SizedBox(height: 12.0.hMax),
          Material(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(22.0.wMin),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('property-desk'),
              onTap: onAdviser,
              child: Padding(
                padding: EdgeInsets.all(16.0.wMin),
                child: Row(
                  children: [
                    Container(
                      width: 48.0.wMin,
                      height: 48.0.wMin,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.colors.gold100,
                      ),
                      child: PropertyStyles.icon(
                        context,
                        'property_desk',
                        size: 24,
                        color: context.colors.ink900,
                      ),
                    ),
                    SizedBox(width: 14.0.wMin),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.property_desk,
                            style: PropertyStyles.text(
                              context,
                              AppTypography.propertyCardTitle,
                            ),
                          ),
                          Text(
                            context.l10n.property_desk_subtitle,
                            style: PropertyStyles.text(
                              context,
                              AppTypography.propertySupporting,
                              color: PropertyStyles.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: 12.0.hMax),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
            child: Text(
              context.l10n.property_disclaimer,
              style: PropertyStyles.text(
                context,
                AppTypography.propertyDisclaimer,
                color: PropertyStyles.muted(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel(BuildContext context, Widget child) => Container(
    padding: EdgeInsets.all(20.0.wMin),
    decoration: BoxDecoration(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(22.0.wMin),
    ),
    child: child,
  );
  Widget _metrics(BuildContext context, Property p) => LayoutBuilder(
    builder: (context, bounds) {
      final items = [
        (
          'detail_bed',
          context.l10n.property_bedrooms(
            PropertyStyles.number(context, p.bedrooms),
          ),
        ),
        (
          'detail_bath',
          context.l10n.property_bathrooms(
            PropertyStyles.number(context, p.bathrooms),
          ),
        ),
        (
          'detail_area',
          context.l10n.property_square_metres(
            PropertyStyles.number(context, p.area),
          ),
        ),
        (
          'detail_type',
          p.type == PropertyType.other
              ? p.typeLabel
              : PropertyStyles.type(context, p.type),
        ),
      ];
      final columns =
          bounds.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(12.5) > 20
          ? 2
          : 4;
      return Wrap(
        runSpacing: 16.0.hMax,
        children: [
          for (final item in items)
            SizedBox(
              width: bounds.maxWidth / columns,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.0.wMin),
                child: Column(
                  children: [
                    PropertyStyles.icon(
                      context,
                      item.$1,
                      size: 26,
                      color: context.colors.onSurface,
                    ),
                    SizedBox(height: 8.0.hMax),
                    Text(
                      item.$2,
                      textAlign: TextAlign.center,
                      style: PropertyStyles.text(
                        context,
                        AppTypography.propertyMetric,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
  Widget _facts(BuildContext context, Property p) {
    final rows = [
      if (p.reference != null) (context.l10n.property_reference, p.reference!),
      (
        context.l10n.property_type,
        p.type == PropertyType.other
            ? p.typeLabel
            : PropertyStyles.type(context, p.type),
      ),
      (context.l10n.property_status, PropertyStyles.status(context, p.status)),
      if (p.community != null)
        (
          context.l10n.property_community,
          PropertyStyles.label(context, p.community!),
        ),
      if (p.city != null)
        (context.l10n.property_city, PropertyStyles.label(context, p.city!)),
      (
        context.l10n.property_country,
        PropertyStyles.label(context, detail.country.name),
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: EdgeInsets.symmetric(vertical: 12.0.hMax),
            decoration: BoxDecoration(
              border: i == 0
                  ? null
                  : Border(top: BorderSide(color: context.colors.outline)),
            ),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final label = Text(
                      rows[i].$1,
                      style: PropertyStyles.text(
                        context,
                        AppTypography.propertyBody.copyWith(height: 1.5),
                        color: PropertyStyles.muted(context),
                      ),
                    ),
                    value = Text(
                      rows[i].$2,
                      style: PropertyStyles.text(
                        context,
                        AppTypography.propertyFact,
                      ),
                    );
                return bounds.maxWidth < 240 ||
                        MediaQuery.textScalerOf(context).scale(14) > 22
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          label,
                          SizedBox(height: 4.0.hMax),
                          value,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: label),
                          SizedBox(width: 12.0.wMin),
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: value,
                            ),
                          ),
                        ],
                      );
              },
            ),
          ),
      ],
    );
  }

  Widget _map(BuildContext context, Property p) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(22.0.wMin),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 128.0.hMax,
          color: context.colors.ink900Alpha12,
          alignment: Alignment.center,
          child: Container(
            width: 40.0.wMin,
            height: 40.0.wMin,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.gold500,
            ),
            child: PropertyStyles.icon(context, 'map_pin', size: 22),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 20.0.wMin,
            vertical: 12.0.hMax,
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final location = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PropertyStyles.label(context, p.location),
                    style: PropertyStyles.text(
                      context,
                      AppTypography.propertyCardTitle,
                    ),
                  ),
                  Text(
                    context.l10n.property_address_note,
                    style: PropertyStyles.text(
                      context,
                      AppTypography.propertySupporting,
                      color: PropertyStyles.muted(context),
                    ),
                  ),
                ],
              );
              final link = TextButton(
                key: const ValueKey('property-map'),
                onPressed: onMap,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        context.l10n.property_open_map,
                        style: PropertyStyles.text(
                          context,
                          AppTypography.propertyProgramme.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 6.0.wMin),
                    PropertyStyles.icon(
                      context,
                      'external',
                      size: 13,
                      color: context.colors.onSurface,
                    ),
                  ],
                ),
              );
              return bounds.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(12.5) > 18
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        location,
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: link,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: location),
                        link,
                      ],
                    );
            },
          ),
        ),
      ],
    ),
  );
}

class PropertyContactFooter extends StatelessWidget {
  const PropertyContactFooter({required this.onPressed, super.key});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surface,
    child: SafeArea(
      top: false,
      minimum: EdgeInsets.fromLTRB(24.0.wMin, 16.0.hMax, 24.0.wMin, 16.0.hMax),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 432),
          child: SizedBox(
            width: double.infinity,
            child: BaseElevatedButton.primary(
              key: const ValueKey('property-contact'),
              label: context.l10n.property_contact,
              iconSpacing: 0,
              trailing: PropertyStyles.icon(
                context,
                'contact_arrow',
                size: 18,
                directional: true,
                color: context.colors.brown950,
              ),
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                minimumSize: Size(0, 56.0.hMax),
                padding: EdgeInsets.symmetric(
                  horizontal: 24.0.wMin,
                  vertical: 14.0.hMax,
                ),
                backgroundColor: context.colors.gold500,
                foregroundColor: context.colors.brown950,
                textStyle: PropertyStyles.text(
                  context,
                  AppTypography.citizenshipCta,
                  color: context.colors.brown950,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
