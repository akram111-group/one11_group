import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/home_overview.dart';
import 'home_styles.dart';

class HomeHeroSection extends StatelessWidget {
  const HomeHeroSection({
    required this.overview,
    required this.onServices,
    required this.onSignIn,
    required this.onTheme,
    required this.onLanguage,
    required this.onSafetyBox,
    this.notificationAction,
    this.scrollController,
    this.authenticated = false,
    super.key,
  });
  final Widget? notificationAction;
  final HomeOverview overview;
  final bool authenticated;
  final ScrollController? scrollController;
  final VoidCallback onServices, onSignIn, onTheme, onLanguage, onSafetyBox;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.home;
    final compact = notificationAction != null;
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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.colors.blackAlpha35,
                          context.colors.blackAlpha45,
                          context.colors.blackAlpha60,
                        ],
                      ),
                    ),
                  ),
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
                12.0.hMax,
                context.dimens.compactPageInset.w - (compact ? 4 : 0),
                16.0.hMax,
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
                        compact: compact,
                        tooltip: context.theme.brightness == Brightness.light
                            ? context.l10n.home_switch_to_dark
                            : context.l10n.home_switch_to_light,
                        icon: assets.theme,
                        onTap: onTheme,
                        buttonKey: const ValueKey('home-theme'),
                      ),
                      if (!compact) SizedBox(width: 8.0.wMin),
                      HomeHeaderAction(
                        compact: compact,
                        tooltip: context.l10n.home_safety_box,
                        icon: assets.safetyBox,
                        onTap: onSafetyBox,
                        buttonKey: const ValueKey('home-safety-box'),
                      ),
                      if (!compact) SizedBox(width: 8.0.wMin),
                      HomeHeaderAction(
                        compact: compact,
                        tooltip: context.l10n.home_switch_language,
                        icon: assets.language,
                        onTap: onLanguage,
                        buttonKey: const ValueKey('home-language'),
                      ),
                      if (compact) notificationAction!,
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                context.dimens.compactPageInset.w,
                24.0.hMax,
                context.dimens.compactPageInset.w,
                16.0.hMax,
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
                  SizedBox(height: 8.0.hMax),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 336.0.wMin),
                    child: Text(
                      context.l10n.home_intro,
                      style: HomeStyles.text(
                        context,
                        AppTypography.homeDescription,
                        color: context.colors.whiteAlpha80,
                      ),
                    ),
                  ),
                  // Padded button targets add four units around their paint.
                  SizedBox(height: 16.0.hMax),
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
            ClipRRect(
              borderRadius: corners,
              child: _Statistics(overview: overview),
            ),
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
    this.compact = true,
    this.unread = false,
  });
  final String tooltip;
  final SvgGenImage icon;
  final VoidCallback onTap;
  final Key buttonKey;
  final bool compact, unread;

  @override
  Widget build(BuildContext context) {
    final surface = context.colors.homeCardSurface;
    final symbol = HomeStyles.icon(
      icon,
      size: 21,
      color: compact ? context.colors.gold500 : context.colors.onSurface,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: compact ? Colors.transparent : surface,
          padding: EdgeInsets.all(compact ? 0 : 9.5.wMin),
          shape: const CircleBorder(),
        ),
        // Keep a 48dp hit target around each 40dp circle in the four-action row.
        icon: !compact
            ? symbol
            : Ink(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surface,
                ),
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      symbol,
                      if (unread)
                        PositionedDirectional(
                          top: -1,
                          end: -1,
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
  const _Statistics({required this.overview});
  final HomeOverview overview;
  @override
  Widget build(BuildContext context) {
    final items = [
      (
        value: '${overview.programmes}',
        label: context.l10n.home_stat_programmes,
      ),
      (
        value: '${overview.countries}+',
        label: context.l10n.home_stat_countries,
      ),
      (
        value: context.l10n.home_years(overview.yearsExperience),
        label: context.l10n.home_stat_experience,
      ),
    ];
    return ColoredBox(
      color: context.colors.warmGray800,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: i == items.length - 1
                        ? null
                        : BorderDirectional(
                            end: BorderSide(color: context.colors.whiteAlpha15),
                          ),
                  ),
                  child: Padding(
                    // The reference clips three units from the strip's base.
                    padding: EdgeInsets.fromLTRB(
                      4.0.wMin,
                      12.0.hMax,
                      4.0.wMin,
                      9.0.hMax,
                    ),
                    child: Column(
                      children: [
                        Text(
                          items[i].value,
                          textDirection: i < 2 ? TextDirection.ltr : null,
                          textAlign: TextAlign.center,
                          style: HomeStyles.text(
                            context,
                            AppTypography.contentAccent,
                            color: context.colors.gold500,
                          ),
                        ),
                        Text(
                          items[i].label,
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
                ),
              ),
          ],
        ),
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
    final image = Assets.icons.png.welcome.citizenship.image(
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
