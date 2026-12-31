import 'package:flutter/material.dart';
import '../../../core/utils/ext/build_context_ext.dart';
import '../data/notification_api.dart';

TextStyle _style(
  BuildContext context,
  double size,
  FontWeight weight, [
  Color? color,
]) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color ?? context.colors.onSurface,
  letterSpacing: size > 20 ? -.26 : -.08,
  height: 1.5,
);

class NotificationHeader extends StatelessWidget {
  const NotificationHeader({
    super.key,
    required this.count,
    required this.hasItems,
    required this.unreadOnly,
    required this.enabled,
    required this.onMarkAll,
    required this.onFilter,
    required this.onToggle,
    required this.toggling,
  });
  final int? count;
  final bool unreadOnly, enabled, toggling, hasItems;
  final VoidCallback? onMarkAll, onToggle;
  final ValueChanged<bool>? onFilter;

  Widget _filter(BuildContext context, bool unread, String label) {
    final selected = unread == unreadOnly;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        shape: const StadiumBorder(),
        color: selected
            ? context.colors.gold500
            : context.colors.accountCardSurface,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onFilter == null ? null : () => onFilter!(unread),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
            child: Text(
              label,
              style: _style(
                context,
                13.5,
                selected ? FontWeight.w600 : FontWeight.w500,
                selected ? context.colors.ink900 : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = Semantics(
      header: true,
      child: Text(
        l.account_notifications,
        style: _style(context, 26, FontWeight.w700),
      ),
    );
    final mark = TextButton(
      onPressed: onMarkAll,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        foregroundColor: context.colors.onSurface,
        minimumSize: const Size(0, 40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        l.notifications_all_read,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 15),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [title, if (hasItems) mark],
        ),
        const SizedBox(height: 13),
        if (hasItems) ...[
          Wrap(
            spacing: 9,
            runSpacing: 8,
            children: [
              _filter(context, false, l.applications_all),
              _filter(
                context,
                true,
                count == null
                    ? l.notifications_unread_filter
                    : '${l.notifications_unread_filter} · $count',
              ),
            ],
          ),
          const SizedBox(height: 13),
        ],
        OutlinedButton(
          key: const ValueKey('notification-toggle'),
          onPressed: onToggle,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            foregroundColor: context.colors.onSurface,
            side: BorderSide(
              color: context.colors.onSurface.withValues(alpha: .16),
            ),
            shape: const StadiumBorder(),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (toggling)
                const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  enabled
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_none_rounded,
                  size: 18,
                  color: onToggle == null ? null : context.colors.onSurface,
                ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  enabled ? l.notifications_disable : l.notifications_enable,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class NotificationRow extends StatelessWidget {
  const NotificationRow({
    super.key,
    required this.item,
    required this.divider,
    required this.focused,
    required this.saving,
    required this.onOpen,
    required this.onRead,
  });
  final InboxItem item;
  final bool divider, focused, saving;
  final VoidCallback? onOpen, onRead;

  String _date(BuildContext context, DateTime value) {
    final elapsed = DateTime.now().difference(value);
    final l = context.l10n;
    if (elapsed.inDays >= 30 || elapsed.inMinutes < -1) {
      return MaterialLocalizations.of(context).formatMediumDate(value);
    }
    if (elapsed.inDays > 0) return l.notifications_days(elapsed.inDays);
    if (elapsed.inHours > 0) return l.notifications_hours(elapsed.inHours);
    if (elapsed.inMinutes > 0) {
      return l.notifications_minutes(elapsed.inMinutes);
    }
    return l.notifications_now;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final muted = colors.brightness == Brightness.light
        ? colors.gray500
        : colors.warmGray400;
    final accent = colors.brightness == Brightness.light
        ? colors.gold700
        : colors.gold500;
    final icon = switch (item.destination.target) {
      NotificationTarget.appointment ||
      NotificationTarget.appointments => Icons.calendar_today_outlined,
      NotificationTarget.applicationTasks => Icons.task_alt_outlined,
      NotificationTarget.assigned => Icons.assignment_outlined,
      NotificationTarget.community => Icons.groups_outlined,
      NotificationTarget.application => null,
      _ => Icons.notifications_none_rounded,
    };
    final hasTitle = item.title.isNotEmpty;
    return Column(
      children: [
        if (divider)
          Divider(
            height: 1,
            thickness: 1,
            color: colors.onSurface.withValues(alpha: .08),
          ),
        Material(
          color: focused
              ? colors.gold500.withValues(alpha: .10)
              : Colors.transparent,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: item.unread
                          ? colors.gold500
                          : colors.accountCardSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: icon == null
                        ? CustomPaint(
                            size: const Size.square(20),
                            painter: _DocumentIcon(
                              item.unread ? colors.ink900 : muted,
                            ),
                          )
                        : Icon(
                            icon,
                            size: 19,
                            color: item.unread ? colors.ink900 : muted,
                          ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasTitle)
                          Text(
                            item.title,
                            style: _style(context, 14, FontWeight.w600),
                          ),
                        if (hasTitle && item.text.isNotEmpty)
                          const SizedBox(height: 3),
                        if (item.text.isNotEmpty || !hasTitle)
                          Text(
                            item.text.isEmpty
                                ? context.l10n.push_new
                                : item.text,
                            style: hasTitle
                                ? _style(
                                    context,
                                    13,
                                    FontWeight.w300,
                                    colors.accountSupportingText,
                                  )
                                : _style(context, 13.5, FontWeight.w400),
                          ),
                        if (item.createdAt case final date?) ...[
                          const SizedBox(height: 4),
                          Text(
                            _date(context, date),
                            style: _style(
                              context,
                              11.5,
                              FontWeight.w500,
                              item.unread ? accent : muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 22,
                    child: Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: saving
                          ? const SizedBox.square(
                              dimension: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : item.unread
                          ? Tooltip(
                              message: context.l10n.notifications_mark_read,
                              child: Semantics(
                                button: true,
                                label: context.l10n.notifications_mark_read,
                                child: InkWell(
                                  onTap: onRead,
                                  child: Align(
                                    alignment: AlignmentDirectional.topEnd,
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        top: 6,
                                        end: 2,
                                        bottom: 19,
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: colors.gold500,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const SizedBox.square(
                                          dimension: 9,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class NotificationPager extends StatelessWidget {
  const NotificationPager({
    super.key,
    required this.page,
    required this.previous,
    required this.next,
  });
  final int page;
  final VoidCallback? previous, next;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget button(
      String label,
      VoidCallback? action,
      AlignmentGeometry alignment,
    ) => Expanded(
      child: Align(
        alignment: alignment,
        child: TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: EdgeInsets.zero,
            foregroundColor: context.colors.onSurface,
            disabledForegroundColor: context.colors.gray400,
          ),
          onPressed: action,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Row(
        children: [
          button(
            l.notifications_previous,
            previous,
            AlignmentDirectional.centerStart,
          ),
          Flexible(
            child: Center(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: context.colors.accountCardSurface,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 14,
                  ),
                  child: Text(
                    l.notifications_page(page),
                    textAlign: TextAlign.center,
                    style: _style(context, 13, FontWeight.w500),
                  ),
                ),
              ),
            ),
          ),
          button(l.notifications_next, next, AlignmentDirectional.centerEnd),
        ],
      ),
    );
  }
}

class _DocumentIcon extends CustomPainter {
  const _DocumentIcon(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.55;
    final sheet = Path()
      ..moveTo(7.5, 18)
      ..lineTo(5, 18)
      ..quadraticBezierTo(3.5, 18, 3.5, 16.5)
      ..lineTo(3.5, 3.5)
      ..quadraticBezierTo(3.5, 2, 5, 2)
      ..lineTo(11, 2)
      ..lineTo(14.5, 5.5)
      ..lineTo(14.5, 8)
      ..moveTo(11, 2)
      ..lineTo(11, 5.5)
      ..lineTo(14.5, 5.5)
      ..moveTo(6.5, 9)
      ..lineTo(11, 9)
      ..moveTo(6.5, 12)
      ..lineTo(8.5, 12)
      ..moveTo(10, 17.8)
      ..lineTo(10.5, 15)
      ..lineTo(16, 9.5)
      ..lineTo(18, 11.5)
      ..lineTo(12.5, 17)
      ..close();
    canvas.drawPath(sheet, pen);
  }

  @override
  bool shouldRepaint(_DocumentIcon oldDelegate) => color != oldDelegate.color;
}
