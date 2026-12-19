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
  static String section(BuildContext context, ServiceCategory category) =>
      switch (category) {
        ServiceCategory.immigration =>
          context.l10n.services_immigration_section,
        ServiceCategory.documents => context.l10n.services_documents_section,
        ServiceCategory.wealth => context.l10n.services_wealth_section,
        ServiceCategory.legal => context.l10n.services_legal_section,
      };
  static String category(BuildContext context, ServiceCategory? category) =>
      switch (category) {
        null => context.l10n.services_all,
        ServiceCategory.immigration => context.l10n.services_immigration,
        ServiceCategory.documents => context.l10n.services_documents,
        ServiceCategory.wealth => context.l10n.services_wealth,
        ServiceCategory.legal => context.l10n.services_legal,
      };
  static String _normalize(String text) => text
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[ً-ٰٟـ]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ى', 'ي');
  static List<CatalogueService> filter(
    BuildContext context,
    ServiceCatalogue catalogue,
    String query,
    ServiceCategory? category,
  ) {
    final normalized = _normalize(query);
    return catalogue.services
        .where(
          (service) =>
              (category == null || service.category == category) &&
              _normalize(
                '${service.name} ${service.arabicName} ${service.keywords.join(' ')} ${section(context, service.category)}',
              ).contains(normalized),
        )
        .toList(growable: false);
  }
}
