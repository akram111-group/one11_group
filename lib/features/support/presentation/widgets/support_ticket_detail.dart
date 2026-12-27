import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/support_ticket.dart';
import '../blocs/support_ticket_details/support_ticket_details_bloc.dart';
import 'support_styles.dart';

/// Read-only client detail: no staff management controls or reply form.
class SupportTicketDetail extends StatefulWidget {
  const SupportTicketDetail({required this.reference, super.key});
  final String reference;
  @override
  State<SupportTicketDetail> createState() => _SupportTicketDetailState();
}

class _SupportTicketDetailState extends State<SupportTicketDetail> {
  final bloc = getIt<SupportTicketDetailsBloc>();
  @override
  void initState() {
    super.initState();
    bloc.add(SupportTicketDetailsRequested(widget.reference));
  }

  @override
  void dispose() {
    unawaited(bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    listener: (_, status) {
      if (status != AuthStatus.authenticated) {
        bloc.add(SupportTicketDetailsReset());
      }
    },
    child: BlocBuilder<AuthBloc, AuthStatus>(
      bloc: getIt<AuthBloc>(),
      builder: (context, auth) => Align(
        alignment: Alignment.bottomCenter,
        widthFactor: 1,
        heightFactor: 1,
        child: ConstrainedBox(
          key: const ValueKey('support-ticket-sheet'),
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(context).height * .9,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: SupportStyles.heading(
                          context,
                          context.l10n.support_ticket_details,
                        ),
                      ),
                      if (auth == AuthStatus.authenticated)
                        IconButton(
                          key: const ValueKey('support-refresh-ticket'),
                          tooltip: context.l10n.support_refresh_tickets,
                          onPressed: () => bloc.add(
                            SupportTicketDetailsRequested(widget.reference),
                          ),
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      IconButton(
                        key: const ValueKey('support-close-ticket'),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonLabel,
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          backgroundColor: context.colors.accountCardSurface,
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    key: const ValueKey('support-ticket-detail-scroll'),
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      0,
                      20,
                      24,
                    ),
                    child: auth != AuthStatus.authenticated
                        ? Text(context.l10n.support_sign_in)
                        : BlocBuilder<
                            SupportTicketDetailsBloc,
                            SupportTicketDetailsState
                          >(
                            bloc: bloc,
                            builder: (context, state) {
                              if (state is SupportTicketDetailsInitial) {
                                return const SizedBox.shrink();
                              }
                              if (state is SupportTicketDetailsLoading) {
                                return const Center(
                                  child: CircularProgressIndicator.adaptive(),
                                );
                              }
                              if (state is SupportTicketDetailsFailure) {
                                return BaseErrorWidget(
                                  failure: state.failure,
                                  onRetry: () => bloc.add(
                                    SupportTicketDetailsRequested(
                                      widget.reference,
                                    ),
                                  ),
                                );
                              }
                              final ticket = state.data!;
                              return SupportTicketDetailsContent(
                                ticket: ticket,
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class SupportTicketDetailsContent extends StatelessWidget {
  const SupportTicketDetailsContent({required this.ticket, super.key});
  final SupportTicket ticket;
  @override
  Widget build(BuildContext context) {
    Widget text(String value, {bool supporting = false, bool title = false}) =>
        Text(
          value,
          style: SupportStyles.text(
            context,
            title
                ? AppTypography.supportRowTitle
                : supporting
                ? AppTypography.caption
                : AppTypography.supportMessage,
            color: supporting ? context.colors.accountSupportingText : null,
          ),
        );
    String date(DateTime value) => DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).format(value.toLocal());
    Widget card(Widget child) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: child,
    );
    Widget reply(String message, {String? author, DateTime? createdAt}) => card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text(author ?? context.l10n.support_reply_author, title: true),
          if (createdAt != null) ...[
            const SizedBox(height: 4),
            text(date(createdAt), supporting: true),
          ],
          const SizedBox(height: 8),
          text(message),
        ],
      ),
    );
    final status = switch (ticket.status) {
      SupportTicketStatus.open => context.l10n.support_status_open,
      SupportTicketStatus.inProgress => context.l10n.support_status_progress,
      SupportTicketStatus.resolved => context.l10n.support_status_resolved,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: text(ticket.reference, title: true),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.theme.brightness == Brightness.light
                          ? context.colors.gold100
                          : context.colors.gold900,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: text(status, title: true),
                  ),
                  if (ticket.topic case final topic?)
                    text(SupportStyles.topic(context, topic), supporting: true),
                ],
              ),
              if (ticket.createdAt case final created?) ...[
                const SizedBox(height: 8),
                text(date(created), supporting: true),
              ],
              const SizedBox(height: 16),
              text(ticket.message),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SupportStyles.heading(context, context.l10n.support_staff_replies),
        const SizedBox(height: 12),
        if (ticket.staffNote case final note?) ...[
          reply(note),
          const SizedBox(height: 12),
        ],
        if (ticket.comments.isEmpty && ticket.staffNote == null)
          card(text(context.l10n.support_no_replies, supporting: true)),
        for (final comment in ticket.comments) ...[
          reply(
            comment.message,
            author: comment.author,
            createdAt: comment.createdAt,
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        text(context.l10n.support_read_only_replies, supporting: true),
      ],
    );
  }
}
