import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/locale_utils.dart';
import '../../../../injection.dart';
import '../../domain/entities/support_ticket.dart';
import '../blocs/support_ticket_details/support_ticket_details_bloc.dart';
import 'support_styles.dart';
import 'support_ticket_badge.dart';

class SupportTicketDetail extends StatelessWidget {
  const SupportTicketDetail({required this.reference, super.key});
  final String reference;

  static Future<void> open(BuildContext context, String reference) async {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => SupportTicketDetail(reference: reference),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    builder: (context, auth) => Scaffold(
      key: const ValueKey('support-ticket-page'),
      backgroundColor: context.colors.surface,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: auth != AuthStatus.authenticated
                ? Column(
                    children: [
                      const _TicketHeader(),
                      Expanded(
                        child: Center(
                          child: Text(context.l10n.support_sign_in),
                        ),
                      ),
                    ],
                  )
                : BlocProvider(
                    key: ValueKey(getIt<AuthBloc>().revision),
                    create: (_) =>
                        getIt<SupportTicketDetailsBloc>()
                          ..add(SupportTicketDetailsRequested(reference)),
                    child: _TicketThread(reference: reference),
                  ),
          ),
        ),
      ),
    ),
  );
}

class _TicketThread extends StatelessWidget {
  const _TicketThread({required this.reference});
  final String reference;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<SupportTicketDetailsBloc, SupportTicketDetailsState>(
    builder: (context, state) {
      final bloc = context.read<SupportTicketDetailsBloc>();
      final ticket = state.data;
      void reload() => bloc.add(SupportTicketDetailsRequested(reference));
      return Column(
        children: [
          _TicketHeader(ticket: ticket),
          Expanded(
            child: switch (state) {
              SupportTicketDetailsFailure(:final failure) => ErrorScrollView(
                error: BaseErrorWidget(failure: failure, onRetry: reload),
              ),
              _ when ticket != null => RefreshIndicator(
                onRefresh: () {
                  // Closing the route while a refresh is pending closes the stream.
                  final done = bloc.stream
                      .where((next) => next is! SupportTicketDetailsLoading)
                      .take(1)
                      .drain<void>();
                  reload();
                  return done;
                },
                child: SingleChildScrollView(
                  key: const ValueKey('support-ticket-detail-scroll'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    24.0.wMin,
                    17.0.hMax,
                    24.0.wMin,
                    32.0.hMax,
                  ),
                  child: SupportTicketDetailsContent(ticket: ticket),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator.adaptive()),
            },
          ),
        ],
      );
    },
  );
}

bool _compactHeader(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 350 ||
    MediaQuery.textScalerOf(context).scale(15) > 19;

class _TicketHeader extends StatelessWidget {
  const _TicketHeader({this.ticket});
  final SupportTicket? ticket;

  @override
  Widget build(BuildContext context) {
    final data = ticket;
    final compact = _compactHeader(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.0.wMin, 4, 20.0.wMin, 4),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('support-close-ticket'),
            tooltip: context.l10n.support_back,
            onPressed: () => Navigator.of(context).pop(),
            padding: const EdgeInsets.all(4),
            icon: Container(
              width: 40.0.wMin,
              height: 40.0.wMin,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.accountCardSurface,
              ),
              child: SupportStyles.icon(
                context,
                Assets.icons.svg.support.ticketBack,
                size: 21,
                directional: true,
              ),
            ),
          ),
          SizedBox(width: 9.0.wMin),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    data == null || compact
                        ? context.l10n.support_ticket_details
                        : '#${data.reference}',
                    textDirection: data == null || compact
                        ? null
                        : TextDirection.ltr,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: SupportStyles.text(
                      context,
                      AppTypography.supportRowTitle,
                    ),
                  ),
                ),
                if (data?.topic case final topic? when !compact)
                  Text(
                    SupportStyles.topic(context, topic),
                    style: SupportStyles.text(
                      context,
                      AppTypography.caption,
                      color: SupportStyles.muted(context),
                    ),
                  ),
              ],
            ),
          ),
          if (data != null && !compact) ...[
            const SizedBox(width: 8),
            SupportTicketBadge(status: data.status),
          ],
        ],
      ),
    );
  }
}

class SupportTicketDetailsContent extends StatelessWidget {
  const SupportTicketDetailsContent({required this.ticket, super.key});
  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final muted = SupportStyles.muted(context);
    final caption = SupportStyles.text(
      context,
      AppTypography.caption,
      color: muted,
    );
    final compact = _compactHeader(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact) ...[
          Text(
            '#${ticket.reference}',
            textDirection: TextDirection.ltr,
            style: SupportStyles.text(context, AppTypography.supportRowTitle),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (ticket.topic case final topic?)
                Text(SupportStyles.topic(context, topic), style: caption),
              SupportTicketBadge(status: ticket.status),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (ticket.subject case final subject?) ...[
          Text(
            context.l10n.support_subject,
            style: SupportStyles.text(
              context,
              AppTypography.supportTopic,
              color: muted,
            ),
          ),
          SizedBox(height: 4.0.hMax),
          Text(
            subject,
            textDirection: LocaleUtils.estimateTextDirection(subject),
            style: SupportStyles.text(
              context,
              AppTypography.supportSection.copyWith(fontSize: 20),
            ),
          ),
          SizedBox(height: 13.0.hMax),
        ],
        _MessageCard(
          sender: context.l10n.support_you,
          message: ticket.message,
          date: ticket.createdAt,
          mine: true,
        ),
        if (ticket.staffNote case final note?)
          _MessageCard(
            sender: context.l10n.support_reply_author,
            message: note,
          ),
        for (final comment in ticket.comments)
          _MessageCard(
            sender: comment.author ?? context.l10n.support_reply_author,
            message: comment.message,
            date: comment.createdAt,
          ),
        if (ticket.staffNote == null && ticket.comments.isEmpty)
          Text(
            context.l10n.support_no_replies,
            style: caption,
            textAlign: TextAlign.center,
          ),
        SizedBox(height: 10.0.hMax),
        Text(
          context.l10n.support_read_only_replies,
          style: caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.sender,
    required this.message,
    this.date,
    this.mine = false,
  });
  final String sender, message;
  final DateTime? date;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: EdgeInsets.only(bottom: 13.0.hMax),
      padding: EdgeInsets.symmetric(horizontal: 14.0.wMin, vertical: 13.0.hMax),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.r16.r),
        color: mine
            ? (context.theme.brightness == Brightness.light
                  ? colors.homeSelectedSurface
                  : colors.gold900)
            : colors.accountCardSurface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 6,
            spacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 14.0.wMin,
                    backgroundColor: mine ? colors.surface : colors.warmGray800,
                    child: mine
                        ? Icon(
                            Icons.person_outline,
                            size: 17.0.wMin,
                            color: colors.onSurface,
                          )
                        : SupportStyles.icon(
                            context,
                            Assets.icons.svg.support.staff,
                            size: 15,
                            color: colors.gold500,
                          ),
                  ),
                  SizedBox(width: 8.0.wMin),
                  Flexible(
                    child: Text(
                      sender,
                      style: SupportStyles.text(
                        context,
                        AppTypography.supportTab,
                      ),
                    ),
                  ),
                ],
              ),
              if (date case final stamp?)
                Text(
                  SupportStyles.date(context, stamp, includeTime: true),
                  style: SupportStyles.text(
                    context,
                    AppTypography.caption.copyWith(fontSize: 11.5),
                    color: SupportStyles.muted(context),
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.0.hMax),
          Text(
            message,
            textDirection: LocaleUtils.estimateTextDirection(message),
            style: SupportStyles.text(
              context,
              AppTypography.supportTab.copyWith(fontWeight: FontWeight.w400),
            ),
          ),
        ],
      ),
    );
  }
}
