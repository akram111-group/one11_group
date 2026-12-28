import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../../injection.dart';
import '../../domain/entities/support_ticket.dart';
import '../blocs/support_tickets/support_tickets_bloc.dart';
import 'support_styles.dart';
import 'support_ticket_badge.dart';
import 'support_ticket_detail.dart';

class SupportTicketHistory extends StatelessWidget {
  const SupportTicketHistory({
    required this.authenticated,
    required this.bloc,
    required this.onSignIn,
    super.key,
  });
  final bool authenticated;
  final SupportTicketsBloc bloc;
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
      : BlocBuilder<SupportTicketsBloc, SupportTicketsState>(
          bloc: bloc,
          builder: (context, state) {
            if (state is SupportTicketsInitial) return const SizedBox.shrink();
            if (state is SupportTicketsLoading) return const ListSkeleton();
            if (state is SupportTicketsFailure) {
              return BaseErrorWidget(
                failure: state.failure,
                onRetry: () => bloc.add(SupportTicketsRequested()),
              );
            }
            final tickets = state.data!;
            return tickets.isEmpty
                ? BaseEmptyWidget(message: context.l10n.support_empty_tickets)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final ticket in tickets)
                        Padding(
                          padding: EdgeInsets.only(bottom: 11.0.hMax),
                          child: _TicketCard(
                            key: ValueKey('support-ticket-${ticket.id}'),
                            ticket: ticket,
                            onOpen: () async {
                              final auth = getIt<AuthBloc>();
                              final revision = auth.revision;
                              await SupportTicketDetail.open(
                                context,
                                ticket.reference,
                              );
                              if (context.mounted &&
                                  auth.state == AuthStatus.authenticated &&
                                  auth.revision == revision) {
                                bloc.add(SupportTicketsRequested());
                              }
                            },
                          ),
                        ),
                    ],
                  );
          },
        );
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onOpen, super.key});
  final SupportTicket ticket;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final latest = ticket.latestReply;
    final date = latest?.createdAt ?? ticket.createdAt;
    final preview = latest?.message ?? ticket.staffNote;
    final author = latest?.author ?? context.l10n.support_reply_author;
    final title = ticket.subject ?? ticket.message;
    final reference = [
      Directionality.of(context) == TextDirection.rtl
          ? '\u2066#${ticket.reference}\u2069'
          : '#${ticket.reference}',
      if (date != null) SupportStyles.date(context, date),
    ].join(' · ');
    final text = SupportStyles.text(
      context,
      AppTypography.supportMessage.copyWith(fontSize: 13),
      color: colors.secondaryText,
    );
    return Material(
      color: colors.accountCardSurface,
      borderRadius: BorderRadius.circular(AppRadius.r18.r),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        hint: context.l10n.support_view_ticket,
        child: InkWell(
          key: ValueKey('support-view-${ticket.id}'),
          onTap: onOpen,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16.0.wMin,
              vertical: 15.0.hMax,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: ticket.topic == null
                      ? WrapAlignment.end
                      : WrapAlignment.spaceBetween,
                  runSpacing: 6,
                  spacing: 8,
                  children: [
                    if (ticket.topic case final topic?)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.0.wMin,
                          vertical: 3.0.hMax,
                        ),
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          color: colors.surface,
                        ),
                        child: Text(
                          SupportStyles.topic(context, topic),
                          style: SupportStyles.text(
                            context,
                            AppTypography.caption.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    SupportTicketBadge(status: ticket.status),
                  ],
                ),
                SizedBox(height: 6.0.hMax),
                Text(
                  title,
                  textDirection: LocaleUtils.estimateTextDirection(title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SupportStyles.text(
                    context,
                    AppTypography.supportRowTitle,
                  ),
                ),
                if (preview != null) ...[
                  SizedBox(height: 6.0.hMax),
                  Text(
                    '$author: $preview',
                    textDirection: LocaleUtils.estimateTextDirection(
                      '$author: $preview',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text,
                  ),
                ],
                SizedBox(height: 6.0.hMax),
                Text(
                  reference,
                  style: SupportStyles.text(
                    context,
                    AppTypography.caption.copyWith(fontSize: 12),
                    color: SupportStyles.muted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
