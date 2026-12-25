import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/application.dart';

abstract final class ApplicationsStyles {
  static bool rtl(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl;
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static String date(BuildContext context, DateTime value) => DateFormat(
    'd MMM yyyy',
    Localizations.localeOf(context).languageCode,
  ).format(value);
  static String number(BuildContext context, int value) =>
      NumberFormat.decimalPattern(
        Localizations.localeOf(context).languageCode,
      ).format(value);
  static String status(BuildContext context, ApplicationStatus status) =>
      switch (status) {
        ApplicationStatus.inProgress => context.l10n.applications_in_progress,
        ApplicationStatus.actionNeeded =>
          context.l10n.applications_action_needed,
        ApplicationStatus.submitted => context.l10n.applications_submitted,
        ApplicationStatus.completed => context.l10n.applications_completed,
        ApplicationStatus.approved => context.l10n.app_status_approved,
        ApplicationStatus.review => context.l10n.app_status_review,
        ApplicationStatus.rejected => context.l10n.app_status_rejected,
        ApplicationStatus.unknown => context.l10n.app_status_unknown,
      };
  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 15,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: Size.square(
      asset.path.endsWith('back.svg')
          ? 18.67
          : asset.path.endsWith('status.svg')
          ? 12.1353
          : asset.path.endsWith('chevron.svg')
          ? 11.2018
          : asset.path.endsWith('note.svg') || asset.path.endsWith('count.svg')
          ? 13.069
          : asset.path.endsWith('documents.svg') ||
                asset.path.endsWith('fees.svg')
          ? 16.8027
          : asset.path.contains('check_') || asset.path.endsWith('start.svg')
          ? 14.9358
          : 14.002,
    ),
    size: size,
    color: color ?? context.colors.accountSupportingText,
    mirrorInRtl: directional,
  );
  static List<SvgGenImage> icons(ApplicationRecord item) {
    final a = Assets.icons.svg.applications;
    return switch (item.id) {
      'VIS-2102' => [
        a.visaStatus,
        a.visaApplicant,
        a.visaSubmitted,
        a.visaType,
        a.visaNote,
      ],
      'ATT-1987' => [
        a.attestationStatus,
        a.attestationApplicant,
        a.attestationSubmitted,
        a.attestationType,
        a.attestationNote,
      ],
      'RBI-2088' => [
        a.residencyStatus,
        a.residencyApplicant,
        a.residencySubmitted,
        a.residencyType,
        a.residencyNote,
      ],
      _ => [a.cbiStatus, a.cbiApplicant, a.cbiSubmitted, a.cbiType, a.cbiNote],
    };
  }
}
