import 'package:flutter/material.dart';

import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/application.dart';
import 'applications_styles.dart';

class ApplicationFilters extends StatelessWidget {
  const ApplicationFilters({
    required this.status,
    required this.owner,
    required this.count,
    required this.onStatusChanged,
    required this.onChooseOwner,
    super.key,
  });

  static const _tabs = <ApplicationStatus?>[
    null,
    ApplicationStatus.inProgress,
    ApplicationStatus.actionNeeded,
    ApplicationStatus.submitted,
    ApplicationStatus.completed,
  ];
  final ApplicationStatus? status;
  final ApplicationOwner? owner;
  final int? count;
  final ValueChanged<ApplicationStatus?> onStatusChanged;
  final VoidCallback onChooseOwner;

  @override
  Widget build(BuildContext context) {
    final name = owner?.label(ApplicationsStyles.rtl(context));
    final countLabel = count == null
        ? const SizedBox.shrink()
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ApplicationsStyles.icon(
                context,
                Assets.icons.svg.applications.count,
                size: 14,
              ),
              SizedBox(width: 8.0.wMin),
              Flexible(
                child: Text(
                  context.l10n.applications_count(count!),
                  key: const ValueKey('applications-count'),
                  style: ApplicationsStyles.text(
                    context,
                    AppTypography.applicationsCount,
                    color: context.colors.portalSupportingText,
                  ),
                ),
              ),
            ],
          );
    final ownerTab = TextButton(
      key: const ValueKey('applications-owner'),
      onPressed: onChooseOwner,
      style: TextButton.styleFrom(
        backgroundColor: context.colors.accountCardSurface,
        foregroundColor: context.colors.onSurface,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: EdgeInsetsDirectional.fromSTEB(
          16.0.wMin,
          8.0.hMax,
          14.0.wMin,
          8.0.hMax,
        ),
        shape: const StadiumBorder(),
        splashFactory: NoSplash.splashFactory,
        overlayColor: Colors.transparent,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.applications_owner,
            style: ApplicationsStyles.text(
              context,
              AppTypography.applicationsCount,
              color: context.colors.portalSupportingText,
            ),
          ),
          SizedBox(width: 10.0.wMin),
          Flexible(
            child: Text(
              name ?? context.l10n.applications_all,
              style: ApplicationsStyles.text(
                context,
                AppTypography.applicationsCount,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: 10.0.wMin),
          ApplicationsStyles.icon(
            context,
            Assets.icons.svg.applications.ownerChevron,
            size: 12,
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 16.0.hMax),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 24.0.wMin),
          child: Row(
            children: [
              for (final value in _tabs)
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 10.0.wMin),
                  child: _FilterTab(
                    key: ValueKey(
                      'applications-filter-${value?.name ?? 'all'}',
                    ),
                    selected: status == value,
                    onPressed: () => onStatusChanged(value),
                    child: Text(
                      value == null
                          ? context.l10n.applications_all
                          : ApplicationsStyles.status(context, value),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            28.0.wMin,
            6.0.hMax,
            24.0.wMin,
            0,
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(13.5) / 13.5;
              if (bounds.maxWidth < 270 * scale) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    countLabel,
                    SizedBox(height: 4.0.hMax),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: ownerTab,
                    ),
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  countLabel,
                  SizedBox(width: 8.0.wMin),
                  Flexible(child: ownerTab),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.selected,
    required this.onPressed,
    required this.child,
    super.key,
  });

  final bool selected;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: TextButton(
        onPressed: onPressed,
        style:
            TextButton.styleFrom(
              backgroundColor: selected
                  ? colors.primary
                  : colors.accountCardSurface,
              foregroundColor: foreground,
              textStyle: ApplicationsStyles.text(
                context,
                AppTypography.portalFilter,
                color: foreground,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.padded,
              padding: EdgeInsets.symmetric(
                horizontal: 20.0.wMin,
                vertical: 10.0.hMax,
              ),
              shape: const StadiumBorder(),
              animationDuration: Duration.zero,
              splashFactory: NoSplash.splashFactory,
              overlayColor: Colors.transparent,
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? BorderSide(color: colors.onSurface)
                    : BorderSide.none,
              ),
            ),
        child: child,
      ),
    );
  }
}
