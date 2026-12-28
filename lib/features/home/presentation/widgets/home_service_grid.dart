import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/home_overview.dart';
import 'home_styles.dart';

extension HomeServicePresentation on HomeServiceType {
  String title(BuildContext context) => switch (this) {
    HomeServiceType.citizenship => context.l10n.home_citizenship,
    HomeServiceType.attestation => context.l10n.home_attestation,
    HomeServiceType.realEstate => context.l10n.home_real_estate,
    HomeServiceType.visa => context.l10n.home_visa_application,
  };
  String subtitle(BuildContext context, HomeOverview overview) =>
      switch (this) {
        HomeServiceType.citizenship => context.l10n.home_programme_count(
          overview.programmes,
        ),
        HomeServiceType.attestation => context.l10n.home_same_day,
        HomeServiceType.realEstate => context.l10n.home_curated_portfolio,
        HomeServiceType.visa => context.l10n.home_destination_count(
          overview.countries,
        ),
      };
  String action(BuildContext context) => switch (this) {
    HomeServiceType.citizenship => context.l10n.home_explore,
    HomeServiceType.attestation => context.l10n.home_start,
    HomeServiceType.realEstate => context.l10n.home_browse,
    HomeServiceType.visa => context.l10n.home_apply,
  };
  SvgGenImage get arrow => switch (this) {
    HomeServiceType.citizenship => Assets.icons.svg.home.citizenshipArrow,
    HomeServiceType.attestation => Assets.icons.svg.home.attestationArrow,
    HomeServiceType.realEstate => Assets.icons.svg.home.realEstateArrow,
    HomeServiceType.visa => Assets.icons.svg.home.visaArrow,
  };
}

extension HomeServiceCardPresentation on HomeService {
  String title(BuildContext context) {
    final localized =
        Directionality.of(context) == TextDirection.rtl && arabicName.isNotEmpty
        ? arabicName
        : englishName;
    return localized.isNotEmpty ? localized : type!.title(context);
  }

  String subtitle(BuildContext context, HomeOverview overview) =>
      !overview.statisticsVerified &&
          (type == HomeServiceType.citizenship || type == HomeServiceType.visa)
      ? ''
      : type?.subtitle(context, overview) ?? '';
  String action(BuildContext context) =>
      type?.action(context) ?? context.l10n.home_explore;
  SvgGenImage get arrow => (type ?? HomeServiceType.citizenship).arrow;
}

double _cardWidth(BuildContext context, double available) {
  if (available < 300 || MediaQuery.textScalerOf(context).scale(16) > 20) {
    return available;
  }
  return (available - 12.0.wMin) / 2;
}

double _illustrationHeight(double width) => (width * .463).clamp(72.0, 130.0);

class HomeServiceSkeleton extends StatelessWidget {
  const HomeServiceSkeleton({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = _cardWidth(context, bounds.maxWidth);
      return BaseShimmerWidget(
        child: Wrap(
          spacing: 12.0.wMin,
          runSpacing: 12.0.hMax,
          children: [
            for (var i = 0; i < 4; i++)
              SizedBox(
                width: width,
                child: SkeletonBlock(
                  height: _illustrationHeight(width) + 148,
                  radius: AppRadius.r22,
                ),
              ),
          ],
        ),
      );
    },
  );
}

class HomeServiceGrid extends StatelessWidget {
  const HomeServiceGrid({
    required this.overview,
    required this.services,
    required this.onNavigate,
    super.key,
  });
  final HomeOverview overview;
  final List<HomeService> services;
  final ValueChanged<HomeService> onNavigate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = _cardWidth(context, bounds.maxWidth);
      final columns = width == bounds.maxWidth ? 1 : 2;
      final gap = 12.0.wMin;
      double textHeight(String text, TextStyle style, double available) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: math.max(1, available));
        final height = painter.height;
        painter.dispose();
        return height;
      }

      double height(HomeService service) {
        final contentWidth = width - 48.0.wMin;
        final subtitle = service.subtitle(context, overview);
        final titleStyle = HomeStyles.text(
          context,
          AppTypography.homeServiceTitle,
        );
        final titleHeight = textHeight(
          service.title(context),
          titleStyle,
          contentWidth,
        );
        final subtitleHeight = subtitle.isEmpty
            ? 0
            : 4.0.hMax +
                  textHeight(subtitle, _subtitleStyle(context), contentWidth);
        final actionHeight = textHeight(
          service.action(context),
          HomeStyles.text(context, AppTypography.tag),
          contentWidth - 48.0.wMin,
        );
        return _illustrationHeight(width) +
            10.0.wMin +
            28.0.hMax +
            math.max(
              titleHeight,
              2 * titleStyle.height! * titleStyle.fontSize!,
            ) +
            subtitleHeight +
            12.0.hMax +
            16.0.hMax +
            math.max(24.0.wMin, actionHeight);
      }

      final heights = services.map(height).toList();
      return Wrap(
        spacing: gap,
        runSpacing: 12.0.hMax,
        children: [
          for (var index = 0; index < services.length; index++)
            SizedBox(
              width: width,
              height: columns == 1
                  ? heights[index]
                  : math.max(
                      heights[index - index % 2],
                      heights[math.min(
                        index - index % 2 + 1,
                        services.length - 1,
                      )],
                    ),
              child: _ServiceCard(
                illustrationHeight: _illustrationHeight(width),
                service: services[index],
                overview: overview,
                onTap: () => onNavigate(services[index]),
              ),
            ),
        ],
      );
    },
  );
}

TextStyle _subtitleStyle(BuildContext context) => HomeStyles.text(
  context,
  AppTypography.caption,
  color: context.theme.brightness == Brightness.light
      ? context.colors.gray500
      : context.colors.homeSupportingText,
).copyWith(fontSize: 11.5);

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.illustrationHeight,
    required this.service,
    required this.overview,
    required this.onTap,
  });
  final double illustrationHeight;
  final HomeService service;
  final HomeOverview overview;
  final VoidCallback onTap;

  Widget _image(BuildContext context) {
    final fallback = Icon(
      Icons.business_center_outlined,
      color: context.colors.homeSupportingText,
    );
    final image = service.image;
    return SizedBox(
      height: illustrationHeight,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: image == null
            ? Center(child: fallback)
            : BaseNetworkImage(
                url: image.toString(),
                thumbnail: true,
                fit: BoxFit.contain,
                errorBuilder: (_) => Center(child: fallback),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = service.subtitle(context, overview);
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.r22);
    return Semantics(
      key: ValueKey('home-service-${service.key}'),
      onTap: onTap,
      button: true,
      label: [
        service.title(context),
        subtitle,
        service.action(context),
      ].where((s) => s.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: colors.ink900Alpha35,
              offset: const Offset(0, 10),
              blurRadius: 28,
              spreadRadius: -16,
            ),
          ],
        ),
        child: Material(
          color: colors.homeCardSurface,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _image(context),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      10.0.wMin,
                      0,
                      10.0.wMin,
                      10.0.wMin,
                    ),
                    child: Padding(
                      key: ValueKey('home-service-panel-${service.key}'),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.0.wMin,
                        vertical: 14.0.hMax,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            service.title(context),
                            style: HomeStyles.text(
                              context,
                              AppTypography.homeServiceTitle,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            SizedBox(height: 4.0.hMax),
                            Text(subtitle, style: _subtitleStyle(context)),
                          ],
                          const Spacer(),
                          SizedBox(height: 12.0.hMax),
                          Container(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              14.0.wMin,
                              8.0.hMax,
                              6.0.wMin,
                              8.0.hMax,
                            ),
                            decoration: ShapeDecoration(
                              color: colors.gold500,
                              shape: const StadiumBorder(),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    service.action(context),
                                    style: HomeStyles.text(
                                      context,
                                      AppTypography.tag,
                                      color: colors.brown950,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 4.0.wMin),
                                Container(
                                  width: 24.0.wMin,
                                  height: 24.0.wMin,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colors.warmGray800,
                                    shape: BoxShape.circle,
                                  ),
                                  child: HomeStyles.icon(
                                    service.arrow,
                                    size: 13,
                                    directional: true,
                                    color: colors.white,
                                  ),
                                ),
                              ],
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
        ),
      ),
    );
  }
}
