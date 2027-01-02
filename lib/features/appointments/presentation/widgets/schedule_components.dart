import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/appointment_request.dart';
import 'appointments_styles.dart';

abstract final class ScheduleStyles {
  static const label = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.5,
  );
  static const input = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const button = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: -.08,
  );
  static final icons = Assets.icons.svg.appointments;
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => AppointmentsStyles.text(context, token, color: color);
  static Widget chevron(
    BuildContext context, {
    bool view = false,
    Color? color,
  }) => BaseSvgIcon(
    asset: view ? icons.scheduleView : icons.scheduleNext,
    sourceSize: Size.square(view ? 14.9358 : 16.8027),
    size: view ? 16 : 18,
    mirrorInRtl: true,
    color: color ?? context.colors.onSurface,
  );
}

class ScheduleCircle extends StatelessWidget {
  const ScheduleCircle({
    required this.onTap,
    this.support = false,
    this.confirmation = false,
    super.key,
  });
  final VoidCallback? onTap;
  final bool support, confirmation;
  @override
  Widget build(BuildContext context) {
    final icons = ScheduleStyles.icons;
    return IconButton(
      tooltip: support
          ? context.l10n.support_title
          : MaterialLocalizations.of(context).backButtonTooltip,
      padding: EdgeInsets.zero,
      onPressed: onTap,
      icon: Container(
        width: 40.wMin,
        height: 40.wMin,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: confirmation
              ? context.colors.accountCardSurface
              : context.colors.surface,
        ),
        child: BaseSvgIcon(
          asset: support
              ? icons.scheduleSupport
              : confirmation
              ? icons.scheduleReturn
              : icons.scheduleBack,
          sourceSize: Size.square(support ? 19.6032 : 18.6697),
          size: support ? 21 : 20,
          mirrorInRtl: !support,
          color: context.colors.onSurface,
        ),
      ),
    );
  }
}

class ScheduleFooter extends StatelessWidget {
  const ScheduleFooter({
    required this.onTap,
    this.viewLabel,
    this.review = false,
    this.loading = false,
    super.key,
  });
  final VoidCallback? onTap;
  final String? viewLabel;
  bool get view => viewLabel != null;
  final bool loading, review;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: EdgeInsets.fromLTRB(
      24.wMin,
      view ? 24 : 16,
      24.wMin,
      MediaQuery.viewInsetsOf(context).bottom > 0
          ? 8
          : view
          ? 36
          : 32,
    ),
    child: BaseElevatedButton(
      key: ValueKey(view ? 'schedule-view' : 'schedule-send'),
      onPressed: onTap,
      label: view
          ? viewLabel!
          : review
          ? context.l10n.booking_review
          : context.l10n.schedule_send,
      loading: loading,
      iconSpacing: view ? 8 : 0,
      trailing: ScheduleStyles.chevron(
        context,
        view: view,
        color: context.colors.brown950,
      ),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 56),
        elevation: 0,
        backgroundColor: context.colors.gold500,
        foregroundColor: context.colors.brown950,
        textStyle: ScheduleStyles.text(context, ScheduleStyles.button),
        shape: const StadiumBorder(),
      ),
    ),
  );
}

class ScheduleMethods extends StatelessWidget {
  const ScheduleMethods({
    required this.selected,
    required this.onSelect,
    super.key,
  });
  final MeetingType selected;
  final ValueChanged<MeetingType> onSelect;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = {
      MeetingType.virtual: l.schedule_virtual,
      MeetingType.physical: l.schedule_physical,
      MeetingType.phone: l.schedule_phone,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final method in MeetingType.values) ...[
            if (method != MeetingType.virtual) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                selected: selected == method,
                button: true,
                child: Material(
                  color: method == selected
                      ? context.colors.homeSelectedSurface
                      : context.colors.accountCardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: method == selected
                        ? BorderSide(color: context.colors.gold500, width: 1.5)
                        : BorderSide.none,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('schedule-${method.name}'),
                    onTap: () => onSelect(method),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 60),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 8,
                      ),
                      child: Text(
                        labels[method]!,
                        textAlign: TextAlign.center,
                        style: ScheduleStyles.text(
                          context,
                          ScheduleStyles.label,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ScheduleField extends StatelessWidget {
  const ScheduleField(
    this.label, {
    required this.id,
    this.controller,
    this.onChanged,
    this.keyboard,
    this.onTap,
    this.value,
    this.hint,
    this.trailing,
    this.multiline = false,
    super.key,
  });
  final String id, label;
  final TextEditingController? controller;
  final VoidCallback? onChanged;
  final TextInputType? keyboard;
  final VoidCallback? onTap;
  final String? value, hint;
  final Widget? trailing;
  final bool multiline;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = ScheduleStyles.text(context, ScheduleStyles.input);
    final fieldKey = ValueKey('schedule-$id');
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$label:',
            style: ScheduleStyles.text(
              context,
              ScheduleStyles.label,
              color: colors.portalSupportingText,
            ),
          ),
          const SizedBox(height: 6),
          Material(
            color: colors.accountCardSurface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: controller != null
                ? Semantics(
                    label: label,
                    child: TextField(
                      key: fieldKey,
                      controller: controller,
                      onChanged: (_) => onChanged?.call(),
                      keyboardType: multiline
                          ? TextInputType.multiline
                          : keyboard,
                      textInputAction: multiline
                          ? TextInputAction.newline
                          : TextInputAction.done,
                      maxLines: multiline ? 4 : 1,
                      maxLength: multiline ? 255 : null,
                      style: style,
                      decoration: InputDecoration(
                        isDense: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15.5,
                        ),
                        constraints: BoxConstraints(
                          minHeight: multiline ? 118 : 52,
                        ),
                      ),
                    ),
                  )
                : Semantics(
                    label: label,
                    button: onTap != null,
                    child: InkWell(
                      key: fieldKey,
                      onTap: onTap,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                value ?? hint ?? '',
                                style: style.copyWith(
                                  color: value == null
                                      ? colors.portalSupportingText
                                      : colors.onSurface,
                                ),
                              ),
                            ),
                            if (trailing != null) ...[
                              const SizedBox(width: 8),
                              trailing!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
