import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'support_styles.dart';

/// The current mobile API can create tickets, but cannot reply to a ticket.
/// Keep the prototype controls visible without collecting an unsendable draft.
class SupportReplyBar extends StatelessWidget {
  const SupportReplyBar({super.key});

  void _explain(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.support_replies_unavailable)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l = context.l10n;
    final input = Material(
      color: colors.accountCardSurface,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        hint: l.support_replies_unavailable,
        child: InkWell(
          key: const ValueKey('ticket-reply-input'),
          onTap: () => _explain(context),
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: 15.0.wMin),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.support_reply_hint,
                    style: SupportStyles.text(
                      context,
                      AppTypography.supportMessage.copyWith(fontSize: 14),
                      color: SupportStyles.muted(context),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('ticket-reply-attach'),
                  tooltip: l.support_attach,
                  onPressed: () => _explain(context),
                  icon: SupportStyles.icon(
                    context,
                    Assets.icons.svg.support.replyAttachment,
                    size: 20,
                    color: colors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final send = BaseElevatedButton.primary(
      key: const ValueKey('ticket-reply-send'),
      label: l.support_send,
      onPressed: () => _explain(context),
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
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.ink900Alpha7)),
      ),
      padding: EdgeInsets.fromLTRB(
        17.0.wMin,
        11,
        17.0.wMin,
        MediaQuery.viewPaddingOf(context).bottom == 0 ? 12 : 0,
      ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (bounds.maxWidth < MediaQuery.textScalerOf(context).scale(218)) {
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
    );
  }
}
