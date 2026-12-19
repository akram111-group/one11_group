import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/home_overview.dart';
import '../home_destination.dart';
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
  HomeDestination get destination => switch (this) {
    HomeServiceType.citizenship => HomeDestination.citizenship,
    HomeServiceType.attestation => HomeDestination.attestation,
    HomeServiceType.realEstate => HomeDestination.realEstate,
    HomeServiceType.visa => HomeDestination.visaApplication,
  };
  // Exact source imagery, including the original card-to-photo assignments.
  AssetGenImage get image => switch (this) {
    HomeServiceType.citizenship => Assets.icons.png.welcome.citizenship,
    HomeServiceType.attestation => Assets.icons.png.welcome.realEstate,
    HomeServiceType.realEstate => Assets.icons.png.welcome.visas,
    HomeServiceType.visa => Assets.icons.png.welcome.advisory,
  };
  SvgGenImage get arrow => switch (this) {
    HomeServiceType.citizenship => Assets.icons.svg.home.citizenshipArrow,
    HomeServiceType.attestation => Assets.icons.svg.home.attestationArrow,
    HomeServiceType.realEstate => Assets.icons.svg.home.realEstateArrow,
    HomeServiceType.visa => Assets.icons.svg.home.visaArrow,
  };
}

class HomeServiceGrid extends StatelessWidget {
  const HomeServiceGrid({
    required this.overview,
    required this.services,
    required this.onNavigate,
    super.key,
  });
  final HomeOverview overview;
  final List<HomeServiceType> services;
  final ValueChanged<HomeDestination> onNavigate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final columns =
          bounds.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(16) > 20
          ? 1
          : 2;
      final gap = 12.0.wMin;
      final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: 12.0.hMax,
        children: [
          for (final service in services)
            SizedBox(
              width: width,
              height: 227.33 * width / 170.5,
              child: _ServiceCard(
                service: service,
                overview: overview,
                onTap: () => onNavigate(service.destination),
              ),
            ),
        ],
      );
    },
  );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.overview,
    required this.onTap,
  });
  final HomeServiceType service;
  final HomeOverview overview;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card.r);
    return Semantics(
      button: true,
      label:
          '${service.title(context)}, ${service.subtitle(context, overview)}, ${service.action(context)}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius),
        child: Material(
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('home-service-${service.name}'),
            onTap: onTap,
            child: Ink.image(
              image: service.image.provider(),
              fit: BoxFit.cover,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PositionedDirectional(
                    start: 10.0.wMin,
                    end: 10.0.wMin,
                    bottom: 9.0.hMax,
                    child: Container(
                      key: ValueKey('home-service-panel-${service.name}'),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.0.wMin,
                        vertical: 14.0.hMax,
                      ),
                      decoration: BoxDecoration(
                        color: context.colors.homeCardSurface,
                        border: Border.all(color: context.colors.homeOutline),
                        borderRadius: BorderRadius.circular(AppRadius.media.r),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            service.title(context),
                            style: HomeStyles.text(
                              context,
                              AppTypography.homeServiceTitle,
                            ),
                          ),
                          SizedBox(height: 4.0.hMax),
                          Text(
                            service.subtitle(context, overview),
                            style: HomeStyles.text(
                              context,
                              AppTypography.caption,
                              color: context.colors.homeSupportingText,
                            ),
                          ),
                          SizedBox(height: 12.0.hMax),
                          Container(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              14.0.wMin,
                              8.0.hMax,
                              6.0.wMin,
                              8.0.hMax,
                            ),
                            decoration: ShapeDecoration(
                              color: context.colors.homeSecondaryAction,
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
                                      color: context.colors.onSurface,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 4.0.wMin),
                                Container(
                                  width: 24.0.wMin,
                                  height: 24.0.wMin,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: context.colors.gold500,
                                    shape: BoxShape.circle,
                                  ),
                                  child: HomeStyles.icon(
                                    service.arrow,
                                    size: 13,
                                    directional: true,
                                    color: context.colors.brown950,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
