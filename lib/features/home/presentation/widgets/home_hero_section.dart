import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/home_statistics/home_statistics_bloc.dart';
import 'home_styles.dart';

class HomeHeroSection extends StatelessWidget {
  const HomeHeroSection({
    required this.onServices,
    required this.onSignIn,
    required this.onTheme,
    required this.onLanguage,
    required this.onSafetyBox,
    required this.notificationAction,
    this.scrollController,
    this.authenticated = false,
    super.key,
  });
  final Widget notificationAction;
  final bool authenticated;
  final ScrollController? scrollController;
  final VoidCallback onServices, onSignIn, onTheme, onLanguage, onSafetyBox;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.home;
    final action = HomeStyles.text(
      context,
      AppTypography.homeHeroAction,
      color: context.colors.brown950,
    );
    final actionStyle = ElevatedButton.styleFrom(
      minimumSize: Size(0, 40.35.hMax),
      padding: EdgeInsets.symmetric(horizontal: 16.0.wMin, vertical: 10.0.hMax),
      textStyle: action,
      elevation: 0,
    );
    final inset = MediaQuery.viewPaddingOf(context).top;
    final corners = BorderRadius.vertical(
      bottom: Radius.circular(AppRadius.section.r),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Extend only the artwork under the transparent pinned status bar.
        Positioned.fill(
          top: -inset,
          child: ClipRRect(
            borderRadius: corners,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _HeroPhoto(scrollController: scrollController),
                ),
                Positioned.fill(
                  child: ColoredBox(color: context.colors.blackAlpha45),
                ),
              ],
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: math.max(0.0, 36.35.hMax - inset)),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                context.dimens.compactPageInset.w,
                8.0.hMax,
                context.dimens.compactPageInset.w - 4,
                12.0.hMax,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Assets.icons.png.home.headerLogo.image(
                      width: 110.0.wMin,
                      height: 36.0.wMin,
                      fit: BoxFit.contain,
                      semanticLabel: context.l10n.app_name,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HomeHeaderAction(
                        tooltip: context.theme.brightness == Brightness.light
                            ? context.l10n.home_switch_to_dark
                            : context.l10n.home_switch_to_light,
                        icon: assets.theme,
                        onTap: onTheme,
                        buttonKey: const ValueKey('home-theme'),
                      ),
                      HomeHeaderAction(
                        tooltip: context.l10n.home_safety_box,
                        icon: assets.safetyBox,
                        onTap: onSafetyBox,
                        buttonKey: const ValueKey('home-safety-box'),
                      ),
                      HomeHeaderAction(
                        tooltip: context.l10n.home_switch_language,
                        icon: assets.language,
                        onTap: onLanguage,
                        buttonKey: const ValueKey('home-language'),
                      ),
                      notificationAction,
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                context.dimens.compactPageInset.w,
                21.0.hMax,
                context.dimens.compactPageInset.w,
                20.0.hMax,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.home_welcome,
                    style: HomeStyles.text(
                      context,
                      AppTypography.homeKicker,
                      color: context.colors.gold500,
                    ),
                  ),
                  SizedBox(height: 8.0.hMax),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 354.0.wMin),
                    child: Text(
                      context.l10n.home_find_programme,
                      style: HomeStyles.text(
                        context,
                        AppTypography.homeHero,
                        color: context.colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: 11.0.hMax),
                  Wrap(
                    spacing: 12.0.wMin,
                    runSpacing: 12.0.hMax,
                    children: [
                      BaseElevatedButton.primary(
                        key: const ValueKey('home-view-services'),
                        label: context.l10n.home_view_services,
                        onPressed: onServices,
                        style: actionStyle,
                        trailing: HomeStyles.icon(
                          assets.heroArrow,
                          size: 15,
                          directional: true,
                        ),
                        iconSpacing: 6,
                      ),
                      if (!authenticated)
                        BaseElevatedButton.primary(
                          key: const ValueKey('home-sign-in'),
                          label: context.l10n.sign_in_title,
                          onPressed: onSignIn,
                          style: actionStyle.copyWith(
                            backgroundColor: WidgetStatePropertyAll(
                              context.colors.white,
                            ),
                            foregroundColor: WidgetStatePropertyAll(
                              context.colors.ink900,
                            ),
                            textStyle: WidgetStatePropertyAll(
                              action.copyWith(fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            ClipRRect(borderRadius: corners, child: const _Statistics()),
          ],
        ),
      ],
    );
  }
}

class HomeHeaderAction extends StatelessWidget {
  const HomeHeaderAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    required this.buttonKey,
    this.unread = false,
  });
  final String tooltip;
  final SvgGenImage icon;
  final VoidCallback onTap;
  final Key buttonKey;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final surface = context.colors.homeCardSurface;
    final symbol = HomeStyles.icon(
      icon,
      size: 21,
      color: context.colors.gold500,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
        ),
        // Keep a 48dp hit target around each 40dp circle in the four-action row.
        icon: Ink(
          width: 40,
          height: 40,
          decoration: BoxDecoration(shape: BoxShape.circle, color: surface),
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                symbol,
                if (unread)
                  PositionedDirectional(
                    top: -3,
                    end: -3,
                    child: Semantics(
                      label: context.l10n.notifications_unread,
                      child: Container(
                        key: const ValueKey('home-notifications-unread'),
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: context.colors.gold500,
                          shape: BoxShape.circle,
                          border: Border.all(color: surface, width: 1.5),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Statistics extends StatelessWidget {
  const _Statistics();

  @override
  Widget build(BuildContext context) {
    final items = context.select((HomeStatisticsBloc bloc) => bloc.state.items);
    if (items.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    String label(String name) => switch (name) {
      'Programmes' => l.home_stat_programmes,
      'Countries' => l.home_stat_countries,
      'Experience' => l.home_stat_experience,
      _ => name,
    };
    String value(String text) {
      final years = RegExp(r'^(\d{1,6}) yrs$').firstMatch(text);
      return years == null ? text : l.home_years(int.parse(years[1]!));
    }

    return ColoredBox(
      key: const ValueKey('home-statistics'),
      color: context.colors.warmGray800,
      child: LayoutBuilder(
        builder: (context, bounds) {
          // Keep up to three equal columns. Larger lists scroll in CMS order.
          final width =
              bounds.maxWidth / (items.length > 3 ? 2.7 : items.length);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in items.indexed)
                    Container(
                      width: width,
                      decoration: BoxDecoration(
                        border: index == items.length - 1
                            ? null
                            : BorderDirectional(
                                end: BorderSide(
                                  color: context.colors.whiteAlpha15,
                                ),
                              ),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.0.wMin,
                        vertical: 12.0.hMax,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            value(item.value),
                            textDirection:
                                RegExp(r'^[0-9.,+%]+$').hasMatch(item.value)
                                ? TextDirection.ltr
                                : null,
                            textAlign: TextAlign.center,
                            style: HomeStyles.text(
                              context,
                              AppTypography.contentAccent,
                              color: context.colors.gold500,
                            ),
                          ),
                          Text(
                            label(item.label),
                            textAlign: TextAlign.center,
                            style: HomeStyles.text(
                              context,
                              AppTypography.homeStatLabel,
                              color: context.colors.whiteAlpha70,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The photo moves slightly slower than content; reduced-motion uses a static image.
class _HeroPhoto extends StatelessWidget {
  const _HeroPhoto({this.scrollController});
  final ScrollController? scrollController;
  @override
  Widget build(BuildContext context) {
    final image = Assets.icons.png.home.skyline.image(
      key: const ValueKey('home-hero-photo'),
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    final scroll = scrollController;
    if (scroll == null || MediaQuery.disableAnimationsOf(context)) return image;
    return LayoutBuilder(
      builder: (context, bounds) => AnimatedBuilder(
        animation: scroll,
        child: image,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            0,
            (scroll.hasClients ? scroll.offset : 0.0)
                    .clamp(0.0, bounds.maxHeight)
                    .toDouble() *
                0.14,
          ),
          child: child,
        ),
      ),
    );
  }
}
