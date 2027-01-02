import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../home_destination.dart';
import 'home_styles.dart';

class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({required this.onNavigate, super.key});
  final ValueChanged<HomeDestination> onNavigate;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.home;
    final items = [
      (
        destination: HomeDestination.visa,
        label: context.l10n.home_shortcut_visa,
        icon: a.visa,
      ),
      (
        destination: HomeDestination.calculator,
        label: context.l10n.home_shortcut_calculator,
        icon: a.calculator,
      ),
      (
        destination: HomeDestination.calendar,
        label: context.l10n.home_shortcut_calendar,
        icon: a.calendar,
      ),
      (
        destination: HomeDestination.support,
        label: context.l10n.home_shortcut_support,
        icon: a.support,
      ),
      (
        destination: HomeDestination.news,
        label: context.l10n.home_shortcut_news,
        icon: a.news,
      ),
      (
        destination: HomeDestination.chat,
        label: context.l10n.home_shortcut_chat,
        icon: a.chat,
      ),
    ];
    final style = HomeStyles.text(
      context,
      AppTypography.quickAction,
    ).copyWith(fontSize: 10, height: 1.44, letterSpacing: -.07);
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
        final columns = bounds.maxWidth >= 288 && scale <= 1.15
            ? 6
            : (bounds.maxWidth / (64 * scale)).floor().clamp(1, 3);
        final width = columns == 6
            ? math.min(54.0, (bounds.maxWidth - 20) / columns)
            : (bounds.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 14,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: Semantics(
                  button: true,
                  label: item.label,
                  excludeSemantics: true,
                  child: InkWell(
                    key: ValueKey('home-shortcut-${item.destination.name}'),
                    onTap: () => onNavigate(item.destination),
                    borderRadius: BorderRadius.circular(17),
                    child: Column(
                      children: [
                        _ShortcutIcon(
                          destination: item.destination,
                          icon: item.icon,
                        ),
                        SizedBox(height: 7.0.hMax),
                        if (columns == 6)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(item.label, style: style),
                          )
                        else
                          Text(
                            item.label,
                            textAlign: TextAlign.center,
                            style: style,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Each tile clips a differently positioned accent behind the exported icon.
class _ShortcutIcon extends StatelessWidget {
  const _ShortcutIcon({required this.destination, required this.icon});
  final HomeDestination destination;
  final SvgGenImage icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gold =
        destination == HomeDestination.visa ||
        destination == HomeDestination.calendar ||
        destination == HomeDestination.news;
    final (left, top, width, height, radius, angle) = switch (destination) {
      HomeDestination.visa => (22.6, 22.6, 48.7, 48.7, 50.0, 0.0),
      HomeDestination.calculator => (
        26.1,
        -13.9,
        41.8,
        41.8,
        12.2,
        math.pi / 15,
      ),
      HomeDestination.calendar => (2.6, -24.4, 48.7, 48.7, 50.0, 0.0),
      HomeDestination.news => (5.2, 29.6, 69.6, 34.8, 50.0, -math.pi / 15),
      _ => (-20.9, 19.1, 55.7, 55.7, 50.0, 0.0),
    };
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox.square(
        dimension: 54,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17.4),
          child: ColoredBox(
            color: gold ? colors.gold500 : colors.warmGray800,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: left,
                  top: top,
                  width: width,
                  height: height,
                  child: Transform.rotate(
                    angle: angle,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: gold ? colors.gold600 : colors.warmGray600,
                        borderRadius: BorderRadius.circular(radius),
                      ),
                    ),
                  ),
                ),
                HomeStyles.icon(
                  icon,
                  size: destination == HomeDestination.chat ? 25.6 : 27.84,
                  color: colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
