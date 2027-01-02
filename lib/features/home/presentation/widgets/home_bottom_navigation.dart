import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../home_destination.dart';
import 'home_styles.dart';

typedef _Destination = ({
  HomeTab tab,
  String label,
  SvgGenImage icon,
  int flex,
});

class HomeBottomNavigation extends StatefulWidget {
  const HomeBottomNavigation({
    required this.onSelected,
    this.selected = HomeTab.home,
    super.key,
  });
  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;

  @override
  State<HomeBottomNavigation> createState() => _HomeBottomNavigationState();
}

class _HomeBottomNavigationState extends State<HomeBottomNavigation> {
  HomeTab? _pressed;

  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.home;
    final viewport = MediaQuery.sizeOf(context);
    final compact = viewport.height < 450 && viewport.width > viewport.height;
    final colors = context.colors;
    final light = colors.brightness == Brightness.light;
    // Equal combined weights on either side keep Services centered in RTL too.
    final items = <_Destination>[
      (
        tab: HomeTab.home,
        label: context.l10n.home_nav_home,
        icon: a.navHome,
        flex: 65,
      ),
      (
        tab: HomeTab.applications,
        label: context.l10n.home_nav_application,
        icon: a.navApplications,
        flex: 80,
      ),
      (
        tab: HomeTab.services,
        label: context.l10n.home_nav_services,
        icon: a.navServices,
        flex: 57,
      ),
      (
        tab: HomeTab.appointments,
        label: context.l10n.home_nav_appointments,
        icon: a.navAppointments,
        flex: 85,
      ),
      (
        tab: HomeTab.account,
        label: context.l10n.home_nav_account,
        icon: a.navAccount,
        flex: 60,
      ),
    ];
    final style = HomeStyles.text(context, AppTypography.homeNavigation);
    final scaler = MediaQuery.textScalerOf(context);
    final enlarged =
        viewport.width < 450 &&
        scaler.scale(style.fontSize!) > style.fontSize! * 1.01;
    final inset = (compact || enlarged ? 8.0 : 16.0).wMin;
    final serviceSize = (compact ? 40.0 : 44.0).wMin;

    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: compact ? 0 : 28.0.wMin),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              compact ? 4 : 8,
              inset,
              compact ? 4 : 0,
            ),
            child: DecoratedBox(
              key: const ValueKey('home-navigation-bar'),
              decoration: BoxDecoration(
                color: colors.homeCardSurface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: light ? colors.ink900Alpha7 : colors.homeOutline,
                ),
                boxShadow: [
                  BoxShadow(
                    color: light ? colors.ink900Alpha35 : colors.blackAlpha45,
                    offset: const Offset(0, 12),
                    // Flutter converts radius to sigma. The design uses a 16 dp sigma.
                    blurRadius: 27,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 7.0.wMin,
                  vertical: compact ? 3 : 6,
                ),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    // Measure the bold variant so a press never resizes the bar.
                    final total = items.fold(0, (sum, item) => sum + item.flex);
                    var labelHeight = 0.0;
                    for (final item in items) {
                      final painter =
                          TextPainter(
                            text: TextSpan(
                              text: item.label,
                              style: style.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            textDirection: Directionality.of(context),
                            textScaler: scaler,
                          )..layout(
                            maxWidth: math.max(
                              1,
                              bounds.maxWidth * item.flex / total - 4.0.wMin,
                            ),
                          );
                      labelHeight = math.max(labelHeight, painter.height);
                      painter.dispose();
                    }
                    final height = math.max(
                      50.0,
                      serviceSize + 2 + labelHeight,
                    );
                    return Row(
                      children: [
                        for (final item in items)
                          Expanded(
                            flex: item.flex,
                            child: _button(
                              context,
                              item,
                              style,
                              serviceSize,
                              height,
                              labelHeight,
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

  Widget _button(
    BuildContext context,
    _Destination item,
    TextStyle style,
    double serviceSize,
    double height,
    double labelHeight,
  ) {
    final colors = context.colors;
    final light = colors.brightness == Brightness.light;
    final service = item.tab == HomeTab.services;
    final active = (_pressed ?? widget.selected) == item.tab;
    final foreground = active
        ? colors.onSurface
        : light
        ? colors.gray500
        : colors.homeSupportingText;
    final fill = light ? colors.gray100 : colors.warmGray700;
    return Semantics(
      selected: widget.selected == item.tab,
      button: true,
      label: item.label,
      excludeSemantics: true,
      // Keep all semantics nodes aligned, including the taller Services control.
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: service ? 0 : 1),
        child: Material(
          color: colors.blackAlpha0,
          child: InkWell(
            key: ValueKey('home-nav-${item.tab.name}'),
            customBorder: const StadiumBorder(),
            splashFactory: NoSplash.splashFactory,
            highlightColor: colors.blackAlpha0,
            onHighlightChanged: (down) {
              if (down || _pressed == item.tab) {
                setState(() => _pressed = down ? item.tab : null);
              }
            },
            onTap: () => widget.onSelected(item.tab),
            child: Container(
              key: ValueKey('home-nav-indicator-${item.tab.name}'),
              height: service ? height : height - 2,
              padding: EdgeInsets.symmetric(horizontal: 2.0.wMin),
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: active && !service ? fill : colors.blackAlpha0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (service)
                    Container(
                      key: const ValueKey('home-services-control'),
                      width: serviceSize,
                      height: serviceSize,
                      decoration: BoxDecoration(
                        color: colors.gold500,
                        shape: BoxShape.circle,
                        border: active
                            ? Border.all(
                                color: colors.brown950,
                                width: 2.0.wMin,
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: HomeStyles.icon(
                        item.icon,
                        size: 32,
                        color: colors.brown950,
                      ),
                    )
                  else
                    SizedBox(
                      key: ValueKey('home-nav-icon-slot-${item.tab.name}'),
                      child: HomeStyles.icon(
                        item.icon,
                        size: 24,
                        color: foreground,
                      ),
                    ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: labelHeight,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        style: style.copyWith(
                          color: foreground,
                          fontWeight: active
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
    );
  }
}
