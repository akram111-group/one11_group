import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/application.dart';
import 'applications_styles.dart';

class ApplicationBack extends StatelessWidget {
  const ApplicationBack({required this.onPressed, super.key});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('applications-back'),
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    padding: EdgeInsets.zero,
    constraints: BoxConstraints(minHeight: 48.0.hMax, minWidth: 48.0.wMin),
    onPressed: onPressed,
    icon: Container(
      width: 40.0.wMin,
      height: 40.0.wMin,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.accountCardSurface,
      ),
      alignment: Alignment.center,
      child: ApplicationsStyles.icon(
        context,
        Assets.icons.svg.applications.back,
        size: 20,
        color: context.colors.onSurface,
        directional: true,
      ),
    ),
  );
}

class ApplicationBadge extends StatelessWidget {
  const ApplicationBadge({required this.item, this.detail = false, super.key});
  final ApplicationRecord item;
  final bool detail;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (background, foreground) = switch (item.status) {
      ApplicationStatus.inProgress => (c.warningContainer, c.warning),
      ApplicationStatus.actionNeeded ||
      ApplicationStatus.rejected => (c.errorContainer, c.error),
      ApplicationStatus.completed => (c.successContainer, c.success),
      _ => (c.infoContainer, c.info),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.0.wMin, vertical: 4.0.hMax),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ApplicationsStyles.icon(
            context,
            switch (item.status) {
              ApplicationStatus.inProgress =>
                detail
                    ? Assets.icons.svg.applications.detailStatus
                    : Assets.icons.svg.applications.cbiStatus,
              ApplicationStatus.actionNeeded || ApplicationStatus.rejected =>
                Assets.icons.svg.applications.visaStatus,
              ApplicationStatus.submitted =>
                Assets.icons.svg.applications.residencyStatus,
              ApplicationStatus.completed =>
                Assets.icons.svg.applications.attestationStatus,
              _ => Assets.icons.svg.applications.cbiStatus,
            },
            size: 13,
            color: foreground,
          ),
          SizedBox(width: 4.0.wMin),
          Flexible(
            child: Text(
              ApplicationsStyles.status(context, item.status),
              style: ApplicationsStyles.text(
                context,
                AppTypography.applicationsBadge,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ApplicationPanel extends StatelessWidget {
  const ApplicationPanel({required this.child, this.padding, super.key});
  final EdgeInsetsGeometry? padding;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? EdgeInsets.all(16.0.wMin),
    decoration: BoxDecoration(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(22.0.wMin),
    ),
    child: child,
  );
}

class ApplicationFacts extends StatelessWidget {
  const ApplicationFacts({required this.item, this.detail = false, super.key});
  final ApplicationRecord item;
  final bool detail;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.applications,
        rtl = ApplicationsStyles.rtl(context),
        icons = ApplicationsStyles.icons(item);
    final facts = <(SvgGenImage, String, String)>[
      if (detail)
        (
          a.reference,
          context.l10n.applications_reference,
          item.reference ?? item.id,
        ),
      (
        detail ? a.detailApplicant : icons[1],
        context.l10n.applications_applicant,
        item.applicantLabel(rtl),
      ),
      (
        detail ? a.detailSubmitted : icons[2],
        context.l10n.applications_submitted,
        ApplicationsStyles.date(context, item.submitted),
      ),
      if (item.type.isNotEmpty || item.arabicType.isNotEmpty)
        (
          detail ? a.detailType : icons[3],
          context.l10n.applications_type,
          rtl ? item.arabicType : item.type,
        ),
      if (detail && item.office != null)
        (
          a.office,
          context.l10n.applications_office,
          rtl ? (item.arabicOffice ?? item.office!) : item.office!,
        ),
    ];
    return Column(
      children: [
        for (var i = 0; i < facts.length; i++)
          Container(
            decoration: BoxDecoration(
              border: detail && i > 0
                  ? Border(top: BorderSide(color: context.colors.outline))
                  : null,
            ),
            padding: EdgeInsets.symmetric(vertical: 10.0.hMax),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final (icon, label, value) = facts[i];
                final left = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ApplicationsStyles.icon(context, icon),
                    SizedBox(width: 8.0.wMin),
                    Flexible(
                      child: Text(
                        label,
                        style: ApplicationsStyles.text(
                          context,
                          AppTypography.applicationsFactLabel,
                          color: context.colors.portalSupportingText,
                        ),
                      ),
                    ),
                  ],
                );
                final right = Text(
                  value,
                  textAlign: TextAlign.end,
                  style: ApplicationsStyles.text(
                    context,
                    AppTypography.applicationsFactValue,
                  ),
                );
                final stacked =
                    constraints.maxWidth < 280 ||
                    MediaQuery.textScalerOf(context).scale(13) > 18;
                return stacked
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          left,
                          SizedBox(height: 4.0.hMax),
                          right,
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: left),
                          SizedBox(width: 8.0.wMin),
                          Expanded(flex: 3, child: right),
                        ],
                      );
              },
            ),
          ),
      ],
    );
  }
}

class ApplicationOutlineButton extends StatelessWidget {
  const ApplicationOutlineButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.trailing = false,
    super.key,
  });
  final String label;
  final SvgGenImage icon;
  final VoidCallback onPressed;
  final bool trailing;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: Size(0, 54.0.hMax),
      padding: EdgeInsets.symmetric(horizontal: 18.0.wMin, vertical: 12.0.hMax),
      side: BorderSide(color: context.colors.outline, width: 1.5),
      shape: const StadiumBorder(),
      foregroundColor: context.colors.onSurface,
    ),
    onPressed: onPressed,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!trailing) ...[
          ApplicationsStyles.icon(
            context,
            icon,
            size: 18,
            color: context.colors.onSurface,
          ),
          SizedBox(width: 12.0.wMin),
        ],
        Flexible(
          fit: trailing ? FlexFit.tight : FlexFit.loose,
          child: Text(
            label,
            textAlign: trailing ? TextAlign.start : TextAlign.center,
            style: ApplicationsStyles.text(
              context,
              AppTypography.applicationsSection,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        if (trailing) ...[
          SizedBox(width: 12.0.wMin),
          ApplicationsStyles.icon(
            context,
            icon,
            size: 16,
            color: context.colors.onSurface,
            directional: true,
          ),
        ],
      ],
    ),
  );
}
