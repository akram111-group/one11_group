import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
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
    ];
    final style = HomeStyles.text(
      context,
      AppTypography.quickAction,
      color: context.colors.homeSupportingText,
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final widths = items.map((item) {
          final painter = TextPainter(
            text: TextSpan(text: item.label, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final width = math.min(
            bounds.maxWidth,
            math.max(62.0.wMin, painter.width + 4.0.wMin),
          );
          painter.dispose();
          return width;
        }).toList();
        final children = <Widget>[
          for (var index = 0; index < items.length; index++)
            _shortcut(
              context,
              items[index].destination,
              items[index].label,
              items[index].icon,
              widths[index],
              style,
            ),
        ];
        if (widths.fold(0.0, (sum, width) => sum + width) > bounds.maxWidth) {
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12.0.wMin,
            runSpacing: 12.0.hMax,
            children: children,
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        );
      },
    );
  }

  Widget _shortcut(
    BuildContext context,
    HomeDestination destination,
    String label,
    SvgGenImage icon,
    double width,
    TextStyle style,
  ) => SizedBox(
    width: width,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('home-shortcut-${destination.name}'),
        onTap: () => onNavigate(destination),
        borderRadius: BorderRadius.circular(AppRadius.r16.r),
        child: Column(
          children: [
            Material(
              color: context.colors.homeCardSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.r16.r),
                side: BorderSide(color: context.colors.homeOutline),
              ),
              child: SizedBox.square(
                dimension: 56.0.wMin,
                child: Center(
                  child: HomeStyles.icon(
                    icon,
                    size: 28,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
            ),
            SizedBox(height: 8.0.hMax),
            Text(label, textAlign: TextAlign.center, style: style),
          ],
        ),
      ),
    ),
  );
}
