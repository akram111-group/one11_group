import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/service_catalogue.dart';

abstract final class ServicesStyles {
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static Widget searchIcon(BuildContext context) => BaseSvgIcon(
    asset: Assets.icons.svg.services.search,
    sourceSize: const Size.square(18.6697),
    size: 20,
    color: context.colors.accountSupportingText,
  );
  static String section(BuildContext context, ServiceCategory value) =>
      switch (value.id) {
        'immigration' => context.l10n.services_immigration_section,
        'documents' => context.l10n.services_documents_section,
        'wealth' => context.l10n.services_wealth_section,
        'legal' => context.l10n.services_legal_section,
        'other' => context.l10n.services_other_section,
        _ => category(context, value),
      };

  static String category(BuildContext context, ServiceCategory? value) {
    if (value == null) return context.l10n.services_all;
    return switch (value.id) {
      'immigration' => context.l10n.services_immigration,
      'documents' => context.l10n.services_documents,
      'wealth' => context.l10n.services_wealth,
      'legal' => context.l10n.services_legal,
      _ =>
        Directionality.of(context) == TextDirection.rtl &&
                value.arabic.isNotEmpty
            ? value.arabic
            : value.english,
    };
  }
}
