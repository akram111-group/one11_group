import 'package:file_picker/file_picker.dart';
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
import '../../../account/presentation/widgets/account_avatar.dart';
import 'support_reply_bar.dart';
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

class _TicketThread extends StatefulWidget {
  const _TicketThread({required this.reference});
  final String reference;

  @override
  State<_TicketThread> createState() => _TicketThreadState();
}

class _TicketThreadState extends State<_TicketThread>
    with WidgetsBindingObserver {
  bool _pendingRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingRead) {
      _readAfterDisplay();
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  void _readAfterDisplay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_pendingRead ||
          ModalRoute.of(context)?.isCurrent != true ||
          getIt<AuthBloc>().state != AuthStatus.authenticated ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      _pendingRead = false;
      context.read<SupportTicketDetailsBloc>().add(
        SupportTicketReadRequested(),
      );
    });
  }

  Future<void> _save(SupportTicketFileReady state) async {
    final bloc = context.read<SupportTicketDetailsBloc>();
    var failed = false;
    try {
      if (ModalRoute.of(context)?.isCurrent == true &&
          getIt<AuthBloc>().state == AuthStatus.authenticated) {
        await FilePicker.saveFile(
          fileName: state.file.name,
          bytes: state.bytes,
        );
      }
    } on Exception {
      failed = true;
    } finally {
      if (mounted && !bloc.isClosed && bloc.state == state) {
        bloc.add(SupportTicketSaveFinished(failed: failed));
      }
    }
  }

  final _scroll = ScrollController();
  final _composerKey = GlobalKey();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<SupportTicketDetailsBloc, SupportTicketDetailsState>(
    listener: (context, state) {
      if (state is SupportTicketDetailsLoading) _pendingRead = true;
      if (_pendingRead && state is SupportTicketDetailsSuccessful) {
        _pendingRead = state.data?.hasNewReply == true;
        if (_pendingRead) _readAfterDisplay();
      }
      if (state is SupportTicketFileReady) _save(state);
      if (state is SupportTicketReplySent) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) {
            _scroll.animateTo(
              _scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      }
      final error = switch (state) {
        SupportTicketReadFailure() => context.l10n.support_read_failed,
        SupportTicketDownloadFailure() => context.l10n.support_download_error,
        _ => null,
      };
      if (error != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
      }
    },
    builder: (context, state) {
      final bloc = context.read<SupportTicketDetailsBloc>();
      final ticket = state.data;
      final inlineComposer =
          MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom <
              320 ||
          MediaQuery.sizeOf(context).height < 480 ||
          MediaQuery.textScalerOf(context).scale(14) > 24;
      void reload() =>
          bloc.add(SupportTicketDetailsRequested(widget.reference));
      final composer = ticket == null || state is SupportTicketDetailsFailure
          ? const SizedBox.shrink()
          : ticket.canReply
          ? SupportReplyBar(key: _composerKey)
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                ticket.status == SupportTicketStatus.closed
                    ? context.l10n.support_ticket_closed
                    : context.l10n.support_reply_disabled,
                textAlign: TextAlign.center,
                style: SupportStyles.text(
                  context,
                  AppTypography.supportMessage,
                  color: SupportStyles.muted(context),
                ),
              ),
            );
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
                  if (bloc.state.busy) return Future<void>.value();
                  // Closing the route while a refresh is pending closes the stream.
                  final done = bloc.stream
                      .where((next) => next is! SupportTicketDetailsLoading)
                      .take(1)
                      .drain<void>();
                  reload();
                  return done;
                },
                child: SingleChildScrollView(
                  controller: _scroll,
                  key: const ValueKey('support-ticket-detail-scroll'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24.0.wMin,
                          17.0.hMax,
                          24.0.wMin,
                          13.0.hMax,
                        ),
                        child: SupportTicketDetailsContent(ticket: ticket),
                      ),
                      if (inlineComposer) composer,
                    ],
                  ),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator.adaptive()),
            },
          ),
          if (!inlineComposer) composer,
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
      padding: EdgeInsetsDirectional.fromSTEB(16.0.wMin, 0, 20.0.wMin, 0),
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
                        : '#${data.displayReference}',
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
            '#${ticket.displayReference}',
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
          ticket: ticket,
          attachment: ticket.hasScreenshot
              ? _Screenshot(ticket: ticket)
              : ticket.initialAttachment == null
              ? null
              : _Download(file: ticket.initialAttachment!),
        ),
        if (ticket.staffNote case final note?)
          _MessageCard(
            sender: context.l10n.support_reply_author,
            message: note,
          ),
        for (final comment in ticket.comments)
          _MessageCard(
            sender: comment.mine
                ? context.l10n.support_you
                : comment.author ?? context.l10n.support_reply_author,
            mine: comment.mine,
            ticket: ticket,
            message: comment.message,
            date: comment.createdAt,
            attachment: comment.attachment == null
                ? null
                : _Download(file: comment.attachment!),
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
    this.ticket,
    this.attachment,
  });
  final String sender, message;
  final DateTime? date;
  final bool mine;
  final SupportTicket? ticket;
  final Widget? attachment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: EdgeInsets.only(bottom: 13.0.hMax),
      padding: EdgeInsets.symmetric(horizontal: 14.0.wMin, vertical: 13.0.hMax),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.r16.r),
        color: mine
            ? SupportStyles.messageBackground(context)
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
                  if (mine)
                    AccountAvatar(
                      name: ticket?.authorName ?? '',
                      avatar: ticket?.avatar,
                      size: 28,
                    )
                  else
                    CircleAvatar(
                      radius: 14.0.wMin,
                      backgroundColor: colors.warmGray800,
                      child: SupportStyles.icon(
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
                      textDirection: LocaleUtils.estimateTextDirection(sender),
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
          if (message.isNotEmpty) SizedBox(height: 8.0.hMax),
          if (message.isNotEmpty)
            Text(
              message,
              textDirection: LocaleUtils.estimateTextDirection(message),
              style: SupportStyles.text(
                context,
                AppTypography.supportTab.copyWith(fontWeight: FontWeight.w400),
              ),
            ),
          if (attachment != null) ...[
            SizedBox(height: 8.0.hMax),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: attachment,
            ),
          ],
        ],
      ),
    );
  }
}

class _Screenshot extends StatelessWidget {
  const _Screenshot({required this.ticket});
  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<SupportTicketDetailsBloc>();
    final state = bloc.state;
    final image = state is SupportTicketDetailsSuccessful ? state.image : null;
    final bytes = image?.bytes.length ?? ticket.screenshotBytes;
    final filename = ticket.screenshotName;
    final label = [
      if (filename != null && filename.isNotEmpty)
        filename
      else
        context.l10n.support_view_screenshot,
      if (bytes != null) '${(bytes / 1024).ceil()} KB',
    ].join(' · ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Material(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('support-view-screenshot'),
                  onTap: image != null || state.busy
                      ? null
                      : () => bloc.add(SupportTicketScreenshotRequested()),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      11.0.wMin,
                      9,
                      13.0.wMin,
                      9,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (state is SupportScreenshotLoading)
                          const SizedBox.square(
                            dimension: 19,
                            child: CircularProgressIndicator.adaptive(
                              strokeWidth: 2,
                            ),
                          )
                        else
                          SupportStyles.icon(
                            context,
                            Assets.icons.svg.support.ticketImage,
                            size: 19,
                            color: context.theme.brightness == Brightness.light
                                ? SupportStyles.replyGold
                                : context.colors.gold500,
                          ),
                        SizedBox(width: 9.0.wMin),
                        Flexible(
                          child: Text(
                            label,
                            textDirection: LocaleUtils.estimateTextDirection(
                              label,
                            ),
                            style: SupportStyles.text(
                              context,
                              AppTypography.supportTopic.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (ticket.initialAttachment case final file?)
              _Download(file: file, compact: true),
          ],
        ),
        if (state is SupportScreenshotFailure)
          Text(context.l10n.support_screenshot_error),
        if (image != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: InteractiveViewer(
                child: Image.memory(
                  image.bytes,
                  fit: BoxFit.contain,
                  cacheWidth: 1200,
                  semanticLabel: context.l10n.support_view_screenshot,
                  errorBuilder: (_, _, _) =>
                      Text(context.l10n.support_screenshot_error),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Download extends StatelessWidget {
  const _Download({required this.file, this.compact = false});
  final SupportAttachment file;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<SupportTicketDetailsBloc>();
    final state = bloc.state;
    final saving = state is SupportTicketDownloading && state.file == file;
    final key = ValueKey('ticket-download-${file.messageId}');
    final onPressed = state.busy
        ? null
        : () => bloc.add(SupportTicketAttachmentRequested(file));
    final icon = saving
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator.adaptive(strokeWidth: 2),
          )
        : SupportStyles.icon(
            context,
            Assets.icons.svg.safetyBox.download,
            size: 18,
            color: context.theme.brightness == Brightness.light
                ? SupportStyles.replyGold
                : context.colors.gold500,
          );
    if (compact) {
      return IconButton(
        key: key,
        tooltip: context.l10n.app_attachment,
        onPressed: onPressed,
        icon: icon,
      );
    }
    return TextButton.icon(
      key: key,
      onPressed: onPressed,
      icon: icon,
      style: TextButton.styleFrom(
        textStyle: SupportStyles.text(
          context,
          AppTypography.supportTopic.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        foregroundColor: context.colors.onSurface,
        backgroundColor: context.colors.surface,
      ),
      label: Text(
        '${file.name} · ${(file.size / 1024).ceil()} KB',
        textDirection: LocaleUtils.estimateTextDirection(file.name),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
