import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/property.dart';
import 'property_icon_geometry.dart';

abstract final class PropertyStyles {
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static String label(BuildContext context, PropertyText text) =>
      text.label(Directionality.of(context) == TextDirection.rtl);
  static String number(BuildContext context, num? value) => value == null
      ? '—'
      : NumberFormat.decimalPattern(
          Localizations.localeOf(context).languageCode,
        ).format(value);
  static String amount(BuildContext context, num value, String currency) =>
      '${switch (currency) {
        'EUR' => '€',
        'USD' => 'US\$',
        'AED' => 'AED ',
        _ => '$currency ',
      }}${number(context, value)}';
  static String price(BuildContext context, Property p) {
    final value = p.price;
    if (value == null) return context.l10n.property_price_missing;
    final display = p.currency.isEmpty
        ? '${number(context, value)} · ${context.l10n.property_currency_unknown}'
        : amount(context, value, p.currency);
    if (p.status != PropertyStatus.rent || p.rentFrequency.isEmpty) {
      return display;
    }
    return p.rentFrequency == 'monthly'
        ? context.l10n.property_monthly_price(display)
        : '$display / ${p.rentFrequency}';
  }

  static String status(BuildContext context, PropertyStatus status) =>
      status == PropertyStatus.sale
      ? context.l10n.property_sale
      : context.l10n.property_rent;
  static String type(BuildContext context, PropertyType type) => switch (type) {
    PropertyType.apartment => context.l10n.property_apartment,
    PropertyType.villa => context.l10n.property_villa,
    PropertyType.house => context.l10n.property_house,
    PropertyType.other => '—',
  };
  static String filter(BuildContext context, PropertyFilter filter) =>
      switch (filter) {
        PropertyFilter.all => context.l10n.property_all,
        PropertyFilter.sale => context.l10n.property_sale,
        PropertyFilter.rent => context.l10n.property_rent,
        PropertyFilter.apartment => context.l10n.property_apartment,
        PropertyFilter.villa => context.l10n.property_villa,
        PropertyFilter.house => context.l10n.property_house,
      };
  static final _assets = {
    for (final a in Assets.icons.svg.realEstate.values)
      a.path.split('/').last.replaceAll('.svg', ''): a,
  };
  static Widget icon(
    BuildContext context,
    String name, {
    double size = 20,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: _assets[name]!,
    sourceSize: propertyIconGeometry[name]!,
    size: size,
    color: color,
    mirrorInRtl: directional,
  );
  static String prefix(Property property) => switch (property.id) {
    'curve-park-6' => 'curve',
    'sea-view-villa' => 'sea',
    'acropolis-apartment' => 'acropolis',
    _ => 'house',
  };
}
