import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/data/utils/file_download.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../../../injection.dart';
import '../../domain/entities/support_ticket.dart';
import '../blocs/support_ticket_details/support_ticket_details_bloc.dart';

import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'support_styles.dart';

class SupportReplyBar extends StatefulWidget {
  const SupportReplyBar({super.key});
  @override
  State<SupportReplyBar> createState() => _SupportReplyBarState();
}

class _SupportReplyBarState extends State<SupportReplyBar> {
  final _text = TextEditingController();
  SupportReplyFile? _file;
  String? _error;
  bool _picking = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_picking || context.read<SupportTicketDetailsBloc>().state.busy) return;
    final auth = getIt<AuthBloc>();
    final revision = auth.revision;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final files = await getIt<MediaPickerUtils>().pickFiles(
        extensions: SupportReplyFile.extensions,
      );
      if (files.isEmpty || !mounted || revision != auth.revision) return;
      final source = files.single;
      final size = await source.length();
      if (size <= 0 || size > SupportReplyFile.maxBytes) {
        throw const FormatException();
      }
      final bytes = await readBoundedBytes(
        source.readAsByteStream(),
        maxBytes: SupportReplyFile.maxBytes,
        current: () => mounted && revision == auth.revision,
      );
      final file = SupportReplyFile(source.name, bytes);
      if (file.contentType == null || bytes.length != size) {
        throw const FormatException();
      }
      if (mounted && revision == auth.revision) _file = file;
    } on FormatException {
      if (mounted) _error = context.l10n.support_reply_file_error;
    } on Exception {
      if (mounted) _error = context.l10n.something_went_wrong_message;
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _send() {
    final bloc = context.read<SupportTicketDetailsBloc>();
    if (_picking || bloc.state.busy) return;
    final text = _text.text.trim();
    if (text.isEmpty && _file == null) {
      setState(() => _error = context.l10n.support_reply_required);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    bloc.add(SupportTicketReplyRequested(text, attachment: _file));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SupportTicketDetailsBloc>().state;
    final busy = _picking || state.busy;
    final colors = context.colors;
    final l = context.l10n;
    final input = Material(
      color: colors.accountCardSurface,
      borderRadius: BorderRadius.circular(24),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('ticket-reply-input'),
              controller: _text,
              readOnly: busy,
              minLines: 1,
              maxLines: 3,
              maxLength: SupportTicketInput.maxMessageLength,
              keyboardType: TextInputType.multiline,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              style: SupportStyles.text(
                context,
                AppTypography.supportMessage.copyWith(fontSize: 14),
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: EdgeInsetsDirectional.fromSTEB(
                  15.0.wMin,
                  12,
                  0,
                  12,
                ),
                hintText: l.support_reply_hint,
                hintMaxLines: 1,
                counterText: '',
                hintStyle: SupportStyles.text(
                  context,
                  AppTypography.supportMessage.copyWith(fontSize: 14),
                  color: SupportStyles.muted(context),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('ticket-reply-attach'),
            tooltip: l.support_attach,
            onPressed: busy ? null : _pick,
            icon: _picking
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : SupportStyles.icon(
                    context,
                    Assets.icons.svg.support.replyAttachment,
                    size: 20,
                    color: colors.secondaryText,
                  ),
          ),
        ],
      ),
    );
    final send = BaseElevatedButton.primary(
      key: const ValueKey('ticket-reply-send'),
      label: l.support_send,
      onPressed: busy ? null : _send,
      loading: state is SupportTicketSending,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: EdgeInsets.symmetric(horizontal: 19.0.wMin, vertical: 12),
        shape: const StadiumBorder(),
        backgroundColor: colors.gold500,
        foregroundColor: colors.brown950,
        textStyle: SupportStyles.text(
          context,
          AppTypography.supportRowTitle.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    return BlocListener<SupportTicketDetailsBloc, SupportTicketDetailsState>(
      listener: (context, next) {
        if (next is SupportTicketReplySent) {
          _text.clear();
          setState(() {
            _file = null;
            _error = null;
          });
        } else if (next is SupportTicketReplyFailure) {
          final failure = next.failure;
          final uncertain =
              failure is ServerFailure &&
              ((failure.statusCode ?? 0) >= 500 ||
                  failure.errorCode == ServerErrorCode.timeout ||
                  failure.errorCode == ServerErrorCode.noInternetConnection ||
                  failure.errorCode == ServerErrorCode.invalidData);
          setState(
            () => _error = uncertain
                ? l.support_reply_uncertain
                : failure.localizedMessage(context),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.ink900Alpha7)),
        ),
        padding: EdgeInsets.fromLTRB(
          17.0.wMin,
          11,
          17.0.wMin,
          MediaQuery.viewPaddingOf(context).bottom == 0 ? 12 : 0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_file case final file?)
              Row(
                children: [
                  SupportStyles.icon(
                    context,
                    Assets.icons.svg.support.attachment,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('ticket-reply-remove'),
                    tooltip: l.support_remove_attachment,
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            _file = null;
                            _error = null;
                          }),
                    icon: const CloseButtonIcon(),
                  ),
                ],
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: SupportStyles.text(
                      context,
                      AppTypography.caption,
                      color: colors.error,
                    ),
                  ),
                ),
              ),
            LayoutBuilder(
              builder: (context, bounds) {
                if (bounds.maxWidth <
                    MediaQuery.textScalerOf(context).scale(218)) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [input, const SizedBox(height: 8), send],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: input),
                    const SizedBox(width: 8),
                    send,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
