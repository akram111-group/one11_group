import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/utils/assets_generated/fonts.gen.dart';

abstract class AppFontSize {
  static const double xxSmall = 10.0;
  static const double xSmall = 12.0;
  static const double small = 14.0;
  static const double medium = 16.0;
  static const double xMed = 18.0;
  static const double large = 20.0;
  static const double xLarge = 24.0;
  static const double xxLarge = 40.0;
  static const double xxxLarge = 48.0;
}

class AppStyles extends TextTheme {
  const AppStyles._({
    super.headlineLarge,
    super.headlineMedium,
    super.headlineSmall,
    super.bodyLarge,
    super.bodyMedium,
    super.bodySmall,
    super.titleLarge,
    super.titleMedium,
    super.titleSmall,
    super.labelLarge,
    super.labelMedium,
    super.labelSmall,
    super.displayLarge,
    super.displayMedium,
    super.displaySmall,
    required this.headings,
    required this.body,
  });

  final AppHeadingStyles headings;

  final AppBodyStyles body;

  factory AppStyles.fromTextTheme({
    required TextTheme textTheme,
    String? fontFamily,
  }) => AppStyles._(
    headlineSmall: textTheme.headlineSmall,
    headlineMedium: textTheme.headlineMedium,
    headlineLarge: textTheme.headlineLarge,
    bodyLarge: textTheme.bodyLarge,
    bodyMedium: textTheme.bodyMedium,
    bodySmall: textTheme.bodySmall,
    titleLarge: textTheme.titleLarge,
    titleMedium: textTheme.titleMedium,
    titleSmall: textTheme.titleSmall,
    labelLarge: textTheme.labelLarge,
    labelMedium: textTheme.labelMedium,
    labelSmall: textTheme.labelSmall,
    displayLarge: textTheme.displayLarge,
    displayMedium: textTheme.displayMedium,
    displaySmall: textTheme.displaySmall,
    headings: AppHeadingStyles.build(fontFamily: fontFamily),
    body: AppBodyStyles.build(fontFamily: fontFamily),
  );

  static AppStyles getAppStyles(
    LanguageEnum languageEnum,
    TextTheme textTheme,
    Color textColor, {
    String? fontFamily,
  }) {
    final resolvedFontFamily = fontFamily ?? languageEnum.fontFamily;
    return AppStyles.fromTextTheme(
      textTheme: textTheme
          .copyWith(
            displayLarge: textTheme.displayLarge?.copyWith(
              fontSize: 32.0.spMin,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: 0,
            ),
            displayMedium: textTheme.displayMedium?.copyWith(
              fontSize: 28.0.spMin,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: 0,
            ),
            displaySmall: textTheme.displaySmall?.copyWith(
              fontSize: 26.0.spMin,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: 0,
            ),
            //
            headlineLarge: textTheme.headlineLarge?.copyWith(
              fontSize: 20.0.spMin,
              fontWeight: FontWeight.w700,
              height: 1.3,
              letterSpacing: 0,
            ),
            headlineMedium: textTheme.headlineMedium?.copyWith(
              fontSize: 15.0.spMin,
              fontWeight: FontWeight.w700,
              height: 1.5,
              letterSpacing: 0,
            ),
            headlineSmall: textTheme.headlineSmall?.copyWith(
              fontSize: 14.0.spMin,
              fontWeight: FontWeight.w600,
              height: 1.45,
              letterSpacing: 0,
            ),
            //
            titleLarge: textTheme.titleLarge?.copyWith(
              fontSize: 18.0.spMin,
              fontWeight: FontWeight.w700,
              height: 1.35,
              letterSpacing: 0,
            ),
            titleMedium: textTheme.titleMedium?.copyWith(
              fontSize: 16.0.spMin,
              fontWeight: FontWeight.w600,
              height: 1.4,
              letterSpacing: 0,
            ),
            titleSmall: textTheme.titleSmall?.copyWith(
              fontSize: 14.0.spMin,
              fontWeight: FontWeight.w600,
              height: 1.4,
              letterSpacing: 0,
            ),
            //
            labelLarge: textTheme.labelLarge?.copyWith(
              fontSize: 16.0.spMin,
              fontWeight: FontWeight.w500,
              height: 1.5,
              letterSpacing: 0,
            ),
            labelMedium: textTheme.labelMedium?.copyWith(
              fontSize: 14.0.spMin,
              fontWeight: FontWeight.w500,
              height: 1.4,
              letterSpacing: 0,
            ),
            labelSmall: textTheme.labelSmall?.copyWith(
              fontSize: 12.0.spMin,
              fontWeight: FontWeight.w500,
              height: 1.35,
              letterSpacing: 0,
            ),
            //
            bodyLarge: textTheme.bodyLarge?.copyWith(
              fontSize: 15.0.spMin,
              fontWeight: FontWeight.w400,
              height: 1.4,
              letterSpacing: 0,
            ),
            bodyMedium: textTheme.bodyMedium?.copyWith(
              fontSize: 14.0.spMin,
              fontWeight: FontWeight.w400,
              height: 1.5,
              letterSpacing: 0,
            ),
            bodySmall: textTheme.bodySmall?.copyWith(
              fontSize: 13.0.spMin,
              fontWeight: FontWeight.w400,
              height: 1.4,
              letterSpacing: 0,
            ),
          )
          .apply(
            fontFamily: resolvedFontFamily,
            displayColor: textColor,
            bodyColor: textColor,
          ),
      fontFamily: resolvedFontFamily,
    );
  }
}

@immutable
class AppHeadingStyles {
  final TextStyle display1;
  final TextStyle display2;
  final TextStyle display3;
  final TextStyle heading1;
  final TextStyle heading2;
  final TextStyle heading3;
  final TextStyle heading4;

  const AppHeadingStyles._({
    required this.display1,
    required this.display2,
    required this.display3,
    required this.heading1,
    required this.heading2,
    required this.heading3,
    required this.heading4,
  });

  factory AppHeadingStyles.build({String? fontFamily}) => AppHeadingStyles._(
    display1: TextStyle(
      fontSize: 44.spMin,
      fontWeight: FontWeight.w800,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.2,
      letterSpacing: 0,
    ),
    display2: TextStyle(
      fontSize: 40.spMin,
      fontWeight: FontWeight.w800,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.2,
      letterSpacing: 0,
    ),
    display3: TextStyle(
      fontSize: 32.spMin,
      fontWeight: FontWeight.w800,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.2,
      letterSpacing: 0,
    ),
    heading1: TextStyle(
      fontSize: 28.spMin,
      fontWeight: FontWeight.w800,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.2,
      letterSpacing: 0,
    ),
    heading2: TextStyle(
      fontSize: 26.spMin,
      fontWeight: FontWeight.w800,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.2,
      letterSpacing: 0,
    ),
    heading3: TextStyle(
      fontSize: 20.spMin,
      fontWeight: FontWeight.w700,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.3,
      letterSpacing: 0,
    ),
    heading4: TextStyle(
      fontSize: 18.spMin,
      fontWeight: FontWeight.w700,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.35,
      letterSpacing: 0,
    ),
  );
}

@immutable
class AppBodyStyles {
  final TextStyle featureBold;
  final TextStyle featureAccent;
  final TextStyle featureEmphasis;
  final TextStyle featureStandard;
  final TextStyle highlightBold;
  final TextStyle highlightAccent;
  final TextStyle highlightEmphasis;
  final TextStyle highlightStandard;
  final TextStyle contentBold;
  final TextStyle contentAccent;
  final TextStyle contentEmphasis;
  final TextStyle contentRegular;
  final TextStyle captionAccent;
  final TextStyle captionEmphasis;
  final TextStyle captionRegular;
  final TextStyle fotonoteAccent;
  final TextStyle fotonoteEmphasis;
  final TextStyle fotonoteRegular;

  const AppBodyStyles._({
    required this.featureBold,
    required this.featureAccent,
    required this.featureEmphasis,
    required this.featureStandard,
    required this.highlightBold,
    required this.highlightAccent,
    required this.highlightEmphasis,
    required this.highlightStandard,
    required this.contentBold,
    required this.contentAccent,
    required this.contentEmphasis,
    required this.contentRegular,
    required this.captionAccent,
    required this.captionEmphasis,
    required this.captionRegular,
    required this.fotonoteAccent,
    required this.fotonoteEmphasis,
    required this.fotonoteRegular,
  });

  factory AppBodyStyles.build({String? fontFamily}) => AppBodyStyles._(
    featureBold: TextStyle(
      fontSize: 15.spMin,
      fontWeight: FontWeight.w700,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    featureAccent: TextStyle(
      fontSize: 15.spMin,
      fontWeight: FontWeight.w600,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    featureEmphasis: TextStyle(
      fontSize: 15.spMin,
      fontWeight: FontWeight.w500,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    featureStandard: TextStyle(
      fontSize: 15.spMin,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    highlightBold: TextStyle(
      fontSize: 16.spMin,
      fontWeight: FontWeight.w700,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    highlightAccent: TextStyle(
      fontSize: 16.spMin,
      fontWeight: FontWeight.w600,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    highlightEmphasis: TextStyle(
      fontSize: 16.spMin,
      fontWeight: FontWeight.w500,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    highlightStandard: TextStyle(
      fontSize: 16.spMin,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
      fontWeight: FontWeight.w400,
    ),
    contentBold: TextStyle(
      fontSize: 14.spMin,
      fontWeight: FontWeight.w700,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    contentAccent: TextStyle(
      fontSize: 14.spMin,
      fontWeight: FontWeight.w600,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    contentEmphasis: TextStyle(
      fontSize: 14.spMin,
      fontWeight: FontWeight.w500,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    contentRegular: TextStyle(
      fontSize: 14.spMin,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.5,
      letterSpacing: 0,
    ),
    captionAccent: TextStyle(
      fontSize: 13.spMin,
      fontWeight: FontWeight.w600,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.4,
      letterSpacing: 0,
    ),
    captionEmphasis: TextStyle(
      fontSize: 13.spMin,
      fontWeight: FontWeight.w500,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.4,
      letterSpacing: 0,
    ),
    captionRegular: TextStyle(
      fontSize: 13.spMin,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.4,
      letterSpacing: 0,
    ),
    fotonoteAccent: TextStyle(
      fontSize: 10.spMin,
      fontWeight: FontWeight.w600,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.35,
      letterSpacing: 0,
    ),
    fotonoteEmphasis: TextStyle(
      fontSize: 10.spMin,
      fontWeight: FontWeight.w500,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.35,
      letterSpacing: 0,
    ),
    fotonoteRegular: TextStyle(
      fontSize: 10.spMin,
      fontFamily: fontFamily ?? FontFamily.nunito,
      height: 1.35,
      letterSpacing: 0,
    ),
  );
}
