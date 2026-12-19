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

/// Services stays at the physical center in both reading directions. Shared
/// icon slots and label heights preserve alignment as translated labels wrap.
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
    final viewport = MediaQuery.sizeOf(context);
    final compact = viewport.height < 450 && viewport.width > viewport.height;
    final iconSlot = compact ? 40.0 : 44.0;
    // Each side totals 235 so the larger Services control stays centered.
    final items = [
      (
        tab: HomeTab.home,
        label: context.l10n.home_nav_home,
        icon: a.navHome,
        flex: 95,
      ),
      (
        tab: HomeTab.applications,
        label: context.l10n.home_nav_applications,
        icon: a.navApplications,
        flex: 140,
      ),
      (
        tab: HomeTab.services,
        label: context.l10n.home_nav_services,
        icon: a.navServices,
        flex: 100,
      ),
      (
        tab: HomeTab.appointments,
        label: context.l10n.home_nav_appointments,
        icon: a.navAppointments,
        flex: 145,
      ),
      (
        tab: HomeTab.account,
        label: context.l10n.home_nav_account,
        icon: a.navAccount,
        flex: 90,
      ),
    ];
    final style = HomeStyles.text(
      context,
      AppTypography.homeNavigation,
    ).copyWith(height: compact ? 1 : AppTypography.homeNavigation.height);
    final enlargedPhoneText =
        viewport.width < 450 &&
        MediaQuery.textScalerOf(context).scale(style.fontSize!) >
            style.fontSize! * 1.01;
    final horizontalInset = compact
        ? 8.0.wMin
        : enlargedPhoneText
        ? 8.0.wMin
        : context.dimens.compactPageInset.w;
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalInset,
              (compact ? 4.0 : 8.0).hMax,
              horizontalInset,
              (compact ? 4.0 : 8.0).hMax,
            ),
            child: DecoratedBox(
              key: const ValueKey('home-navigation-bar'),
              decoration: BoxDecoration(
                color: context.colors.homeCardSurface,
                borderRadius: BorderRadius.circular(AppRadius.navigation.r),
                border: Border.all(color: context.colors.homeOutline),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: (compact ? 4.0 : 6.0).wMin,
                  vertical: 2.0.hMax,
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
                                color: context.colors.blackAlpha0,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.r20.r,
                                ),
                                child: InkWell(
                                  key: ValueKey('home-nav-${item.tab.name}'),
                                  onTap: () => onSelected(item.tab),
                                  splashFactory: NoSplash.splashFactory,
                                  highlightColor: context.colors.blackAlpha0,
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
                                        vertical: 2.0.hMax,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox.square(
                                            dimension: iconSlot.wMin,
                                            child: Center(
                                              child:
                                                  item.tab == HomeTab.services
                                                  ? Container(
                                                      key: const ValueKey(
                                                        'home-services-control',
                                                      ),
                                                      width: iconSlot.wMin,
                                                      height: iconSlot.wMin,
                                                      decoration: BoxDecoration(
                                                        color: context
                                                            .colors
                                                            .gold500,
                                                        shape: BoxShape.circle,
                                                        border:
                                                            selected == item.tab
                                                            ? Border.all(
                                                                color: context
                                                                    .colors
                                                                    .brown950,
                                                                width: 2.0.wMin,
                                                              )
                                                            : null,
                                                      ),
                                                      alignment:
                                                          Alignment.center,
                                                      child: HomeStyles.icon(
                                                        item.icon,
                                                        size: 32,
                                                        color: context
                                                            .colors
                                                            .brown950,
                                                      ),
                                                    )
                                                  : Container(
                                                      key: ValueKey(
                                                        'home-nav-icon-slot-${item.tab.name}',
                                                      ),
                                                      width: 40.0.wMin,
                                                      height: 40.0.wMin,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color:
                                                            selected == item.tab
                                                            ? context
                                                                  .colors
                                                                  .homeSelectedSurface
                                                            : context
                                                                  .colors
                                                                  .blackAlpha0,
                                                      ),
                                                      child: Center(
                                                        child: HomeStyles.icon(
                                                          item.icon,
                                                          size: 24,
                                                          color:
                                                              selected ==
                                                                  item.tab
                                                              ? context
                                                                    .colors
                                                                    .homeSelectedForeground
                                                              : context
                                                                    .colors
                                                                    .homeSupportingText,
                                                        ),
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          SizedBox(height: 2.0.hMax),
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
