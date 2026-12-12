import 'package:flutter/material.dart';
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          SizedBox(
            width: 62.0.wMin,
            child: Semantics(
              button: true,
              label: item.label,
              excludeSemantics: true,
              child: InkWell(
                key: ValueKey('home-shortcut-${item.destination.name}'),
                onTap: () => onNavigate(item.destination),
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
                            item.icon,
                            size: 28,
                            color: context.colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8.0.hMax),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      style: HomeStyles.text(
                        context,
                        AppTypography.quickAction,
                        color: context.colors.homeSupportingText,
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
