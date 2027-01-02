import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'support_styles.dart';

class SupportTicketTabs extends StatelessWidget {
  const SupportTicketTabs({
    required this.history,
    required this.onSelected,
    this.count,
    super.key,
  });
  final bool history;
  final ValueChanged<bool> onSelected;
  final int? count;
  @override
  Widget build(BuildContext context) {
    Widget tab(bool value, String label) => Expanded(
      child: Semantics(
        selected: history == value,
        button: true,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: history == value ? context.colors.surface : null,
            shadows: !history && !value
                ? [
                    BoxShadow(
                      offset: const Offset(0, 1),
                      blurRadius: 3,
                      color: context.colors.ink900Alpha12,
                    ),
                    BoxShadow(
                      spreadRadius: 1,
                      color: context.colors.ink900Alpha12.withValues(
                        alpha: .04,
                      ),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: context.colors.blackAlpha0,
            shape: const StadiumBorder(),
            elevation: 0,
            surfaceTintColor: context.colors.blackAlpha0,
            child: InkWell(
              key: ValueKey(value ? 'support-tab-history' : 'support-tab-new'),
              customBorder: const StadiumBorder(),
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              onTap: () => onSelected(value),
              child: Container(
                constraints: BoxConstraints(minHeight: history ? 40 : 36),
                padding: EdgeInsets.symmetric(
                  horizontal: 8.0.wMin,
                  vertical: 8.0.hMax,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: SupportStyles.text(
                    context,
                    AppTypography.supportTab.copyWith(
                      fontWeight: history == value
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                    color: history == value
                        ? context.colors.onSurface
                        : SupportStyles.muted(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.colors.accountCardSurface,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: EdgeInsets.all(4.0.wMin),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tab(false, context.l10n.support_new_ticket),
              tab(
                true,
                count == null
                    ? context.l10n.support_my_tickets
                    : '${context.l10n.support_my_tickets} ($count)',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
