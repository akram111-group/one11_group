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
    this.scrollController,
    this.authenticated = false,
    super.key,
  });
  final HomeOverview overview;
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
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.section.r),
      ),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: math.max(
                  36.35.hMax,
                  MediaQuery.viewPaddingOf(context).top,
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  context.dimens.compactPageInset.w,
                  12.0.hMax,
                  context.dimens.compactPageInset.w,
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
                        _HeaderAction(
                          tooltip: context.theme.brightness == Brightness.light
                              ? context.l10n.home_switch_to_dark
                              : context.l10n.home_switch_to_light,
                          icon: assets.theme,
                          onTap: onTheme,
                          buttonKey: const ValueKey('home-theme'),
                        ),
                        SizedBox(width: 8.0.wMin),
                        _HeaderAction(
                          tooltip: context.l10n.home_safety_box,
                          icon: assets.safetyBox,
                          onTap: onSafetyBox,
                          buttonKey: const ValueKey('home-safety-box'),
                        ),
                        SizedBox(width: 8.0.wMin),
                        _HeaderAction(
                          tooltip: context.l10n.home_switch_language,
                          icon: assets.language,
                          onTap: onLanguage,
                          buttonKey: const ValueKey('home-language'),
                        ),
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
                        BaseElevatedButton.primary(
                          key: const ValueKey('home-sign-in'),
                          label: authenticated
                              ? context.l10n.home_nav_account
                              : context.l10n.sign_in_title,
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
              _Statistics(overview: overview),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    required this.buttonKey,
  });
  final String tooltip;
  final SvgGenImage icon;
  final VoidCallback onTap;
  final Key buttonKey;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    child: IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: context.colors.homeCardSurface,
        padding: EdgeInsets.all(9.5.wMin),
        shape: const CircleBorder(),
      ),
      icon: HomeStyles.icon(icon, size: 21, color: context.colors.onSurface),
    ),
  );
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
