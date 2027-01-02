import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/support_ticket.dart';
import 'support_styles.dart';

class SupportTicketBadge extends StatelessWidget {
  const SupportTicketBadge({required this.status, super.key});
  final SupportTicketStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (label, background, foreground) = switch (status) {
      SupportTicketStatus.open => (
        context.l10n.support_status_open,
        colors.gold500,
        colors.brown950,
      ),
      SupportTicketStatus.inProgress => (
        context.l10n.support_status_progress,
        colors.warmGray800,
        colors.white,
      ),
      SupportTicketStatus.answered => (
        context.l10n.support_status_answered,
        colors.warmGray800,
        colors.white,
      ),
      SupportTicketStatus.closed => (
        context.l10n.support_status_closed,
        SupportStyles.closedBackground,
        colors.gray700,
      ),
      SupportTicketStatus.resolved => (
        context.l10n.support_status_resolved,
        colors.gray200,
        colors.gray700,
      ),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.0.wMin, vertical: 3.0.hMax),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: SupportStyles.text(
          context,
          AppTypography.supportTopic.copyWith(fontSize: 11.5),
          color: foreground,
        ),
      ),
    );
  }
}
