import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/citizenship_programme.dart';
import 'citizenship_icon_geometry.dart';

abstract final class CitizenshipStyles {
  static bool rtl(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl;
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static String label(BuildContext context, ProgrammeText value) =>
      value.label(rtl(context));
  static String number(BuildContext context, int value) =>
      NumberFormat.decimalPattern(
        Localizations.localeOf(context).languageCode,
      ).format(value);
  static String amount(BuildContext context, int value) =>
      'US\$${number(context, value)}';
  static Widget icon(
    SvgGenImage asset, {
    double size = 20,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: CitizenshipIconGeometry.bounds[asset.path.split('/').last]!,
    size: size,
    color: color,
    mirrorInRtl: directional,
  );
  static List<SvgGenImage> checks(ProgrammeSectionKind kind) {
    final a = Assets.icons.svg.citizenship;
    return switch (kind) {
      ProgrammeSectionKind.investment => [
        a.fundCheck,
        a.realEstateCheck,
        a.bondsCheck,
        a.developmentCheck,
      ],
      ProgrammeSectionKind.eligibility => [
        a.minimumCheck,
        a.criminalCheck,
        a.fundsCheck,
        a.familyCheck,
      ],
      ProgrammeSectionKind.benefits => [
        a.travelCheck,
        a.criminalCheck,
        a.educationCheck,
        a.futureCheck,
      ],
      _ => [],
    };
  }

  static SvgGenImage sectionIcon(ProgrammeSectionKind kind) {
    final a = Assets.icons.svg.citizenship;
    return switch (kind) {
      ProgrammeSectionKind.overview => a.programmeOverview,
      ProgrammeSectionKind.investment => a.investmentOptions,
      ProgrammeSectionKind.eligibility => a.eligibility,
      ProgrammeSectionKind.process => a.applicationProcess,
      ProgrammeSectionKind.benefits => a.benefits,
    };
  }

  static SvgGenImage factIcon(CountryFactKind kind) {
    final a = Assets.icons.svg.citizenship;
    return switch (kind) {
      CountryFactKind.capital => a.capital,
      CountryFactKind.language => a.language,
      CountryFactKind.currency => a.currency,
      CountryFactKind.area => a.area,
    };
  }

  static SvgGenImage investmentIcon(InvestmentKind kind) {
    final a = Assets.icons.svg.citizenship;
    return switch (kind) {
      InvestmentKind.fund => a.fund,
      InvestmentKind.realEstate => a.realEstate,
      InvestmentKind.business => a.business,
    };
  }

  static (SvgGenImage, SvgGenImage, SvgGenImage) actions(CitizenshipTab tab) {
    final a = Assets.icons.svg.citizenship;
    return switch (tab) {
      CitizenshipTab.overview => (a.qualify, a.estimate, a.startArrow),
      CitizenshipTab.steps => (
        a.stepsQualify,
        a.stepsEstimate,
        a.stepsStartArrow,
      ),
      CitizenshipTab.documents => (
        a.documentsQualify,
        a.documentsEstimate,
        a.documentsStartArrow,
      ),
    };
  }
}
