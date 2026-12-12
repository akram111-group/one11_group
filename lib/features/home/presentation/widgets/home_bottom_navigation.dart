import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../home_destination.dart';
import 'home_styles.dart';

/// One balanced bar. The shared label height keeps every icon on one baseline,
/// including when translated labels wrap or platform text size is enlarged.
class HomeBottomNavigation extends StatelessWidget {
  const HomeBottomNavigation({
    required this.onSelected,
    this.selected = HomeTab.home,
    super.key,
  });
  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.home;
    final items = [
      (
        tab: HomeTab.home,
        label: context.l10n.home_nav_home,
        icon: a.navHome,
        flex: 90,
      ),
      (
        tab: HomeTab.services,
        label: context.l10n.home_nav_services,
        icon: a.navServices,
        flex: 95,
      ),
      (
        tab: HomeTab.applications,
        label: context.l10n.home_nav_applications,
        icon: a.navApplications,
        flex: 135,
      ),
      (
        tab: HomeTab.appointments,
        label: context.l10n.home_nav_appointments,
        icon: a.navAppointments,
        flex: 150,
      ),
      (
        tab: HomeTab.account,
        label: context.l10n.home_nav_account,
        icon: a.navAccount,
        flex: 100,
      ),
    ];
    final style = HomeStyles.text(context, AppTypography.homeNavigation);
    return SafeArea(
      top: false,
      bottom: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.dimens.compactPageInset.w,
              8.0.hMax,
              context.dimens.compactPageInset.w,
              math.max(
                12.0.hMax,
                MediaQuery.viewPaddingOf(context).bottom + 8.0.hMax,
              ),
            ),
            child: DecoratedBox(
              key: const ValueKey('home-navigation-bar'),
              decoration: BoxDecoration(
                color: context.colors.homeCardSurface,
                borderRadius: BorderRadius.circular(AppRadius.navigation.r),
                border: Border.all(color: context.colors.homeOutline),
                boxShadow: [
                  BoxShadow(
                    color: context.colors.blackAlpha5,
                    offset: Offset(0, 2.0.hMax),
                    blurRadius: 8.0.r,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 6.0.wMin,
                  vertical: 6.0.hMax,
                ),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final totalFlex = items.fold(
                      0,
                      (sum, item) => sum + item.flex,
                    );
                    var labelHeight = 0.0;
                    for (final item in items) {
                      final labelWidth = math.max(
                        1.0,
                        bounds.maxWidth * item.flex / totalFlex - 4.0.wMin,
                      );
                      final painter = TextPainter(
                        text: TextSpan(
                          text: item.label,
                          style: style.copyWith(fontWeight: FontWeight.w700),
                        ),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                      )..layout(maxWidth: labelWidth);
                      labelHeight = math.max(labelHeight, painter.height);
                      painter.dispose();
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in items)
                          Expanded(
                            flex: item.flex,
                            child: Semantics(
                              selected: selected == item.tab,
                              button: true,
                              label: item.label,
                              excludeSemantics: true,
                              child: Material(
                                color: selected == item.tab
                                    ? context.colors.homeSelectedSurface
                                    : context.colors.blackAlpha0,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.r20.r,
                                ),
                                child: InkWell(
                                  key: ValueKey('home-nav-${item.tab.name}'),
                                  onTap: () => onSelected(item.tab),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.r20.r,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: 56.0.hMax,
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 2.0.wMin,
                                        vertical: 8.0.hMax,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          HomeStyles.icon(
                                            item.icon,
                                            size: 24,
                                            color: selected == item.tab
                                                ? context
                                                      .colors
                                                      .homeSelectedForeground
                                                : context
                                                      .colors
                                                      .homeSupportingText,
                                          ),
                                          SizedBox(height: 4.0.hMax),
                                          SizedBox(
                                            height: labelHeight,
                                            child: Align(
                                              alignment: Alignment.topCenter,
                                              child: Text(
                                                item.label,
                                                textAlign: TextAlign.center,
                                                style: style.copyWith(
                                                  color: selected == item.tab
                                                      ? context
                                                            .colors
                                                            .homeSelectedForeground
                                                      : context
                                                            .colors
                                                            .homeSupportingText,
                                                  fontWeight:
                                                      selected == item.tab
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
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
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
