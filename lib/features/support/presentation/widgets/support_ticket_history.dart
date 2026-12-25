import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/request_builder.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/support_ticket.dart';
import '../blocs/support_cubits.dart';
import 'support_styles.dart';
import 'support_ticket_detail.dart';

class SupportTicketHistory extends StatelessWidget {
  const SupportTicketHistory({
    required this.authenticated,
    required this.cubit,
    required this.onSignIn,
    super.key,
  });
  final bool authenticated;
  final SupportTicketsCubit cubit;
  final VoidCallback onSignIn;
  @override
  Widget build(BuildContext context) => !authenticated
      ? Column(
          children: [
            Text(context.l10n.support_sign_in, style: context.bodyMedium),
            SizedBox(height: 12.0.hMax),
            BaseElevatedButton.primary(
              key: const ValueKey('support-sign-in'),
              label: context.l10n.sign_in_title,
              onPressed: onSignIn,
            ),
          ],
        )
      : RequestBuilder<List<SupportTicket>>(
          cubit: cubit,
          loading: const ListSkeleton(),
          onRetry: cubit.load,
          builder: (context, tickets) => tickets!.isEmpty
              ? BaseEmptyWidget(message: context.l10n.support_empty_tickets)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final ticket in tickets) ...[
                      DecoratedBox(
                        key: ValueKey('support-ticket-${ticket.id}'),
                        decoration: BoxDecoration(
                          color: context.colors.accountCardSurface,
                          borderRadius: BorderRadius.circular(
                            AppRadius.field.r,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.0.wMin,
                            vertical: 16.0.hMax,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                ticket.topic == null
                                    ? ticket.reference
                                    : '${ticket.reference} · ${SupportStyles.topic(context, ticket.topic!)}',
                                style: SupportStyles.text(
                                  context,
                                  AppTypography.supportRowTitle,
                                ),
                              ),
                              SizedBox(height: 4.0.hMax),
                              if (ticket.createdAt != null)
                                Text(
                                  DateFormat.yMMMd(
                                    Localizations.localeOf(context).toString(),
                                  ).format(ticket.createdAt!.toLocal()),
                                  style: SupportStyles.text(
                                    context,
                                    AppTypography.caption,
                                    color: context.colors.accountSupportingText,
                                  ),
                                ),
                              SizedBox(height: 8.0.hMax),
                              Text(
                                ticket.message,
                                style: SupportStyles.text(
                                  context,
                                  AppTypography.supportMessage,
                                ),
                              ),
                              SizedBox(height: 8.0.hMax),
                              Text(
                                switch (ticket.status) {
                                  SupportTicketStatus.open =>
                                    context.l10n.support_status_open,
                                  SupportTicketStatus.inProgress =>
                                    context.l10n.support_status_progress,
                                  SupportTicketStatus.resolved =>
                                    context.l10n.support_status_resolved,
                                },
                                style: SupportStyles.text(
                                  context,
                                  AppTypography.supportTopic,
                                ),
                              ),
                              TextButton(
                                key: ValueKey('support-view-${ticket.id}'),
                                onPressed: () async {
                                  await showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    useSafeArea: true,
                                    builder: (_) => SupportTicketDetail(
                                      reference: ticket.reference,
                                    ),
                                  );
                                  if (context.mounted) {
                                    cubit.load(refresh: true);
                                  }
                                },
                                child: Text(context.l10n.support_view_ticket),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 8.0.hMax),
                    ],
                  ],
                ),
        );
}
