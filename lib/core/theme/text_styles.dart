import 'package:flutter/material.dart';
import 'typography_tokens.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';

abstract class AppFontSize {
  static const double xxSmall = 10;
  static const double xSmall = 12;
  static const double small = 14;
  static const double medium = 16;
  static const double xMed = 18;
  static const double large = 20;
  static const double xLarge = 24;
  static const double xxLarge = 40;
  static const double xxxLarge = 48;
  static const double pageTitle = 26;
  static const double pageStatus = 28;
  static const double pageLarge = 30;
  static const double hero = 36;
  static const double caption = 12.5;
  static const double tab = 13.5;
  static const double button = 16.5;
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
    required this.input,
    required this.headings,
    required this.body,
  });

  /// Figma field text uses font-defined AUTO line height.
  final TextStyle input;

  /// Resolve every feature-specific token using the same spMin convention as
  /// the reference project. Platform text scaling remains enabled.
  TextStyle resolve(TextStyle token, {Color? color}) => AppTypography.resolve(
    token,
    fontFamily: input.fontFamily,
    color: color ?? input.color,
  );

  TextStyle get welcomeBody => resolve(AppTypography.welcomeBody);
  TextStyle get serviceBadge => resolve(AppTypography.serviceBadge);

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
    input: AppTypography.resolve(
      AppTypography.input,
      fontFamily: fontFamily ?? textTheme.bodyMedium?.fontFamily,
      color: textTheme.bodyLarge?.color,
    ),
    headings: AppHeadingStyles.build(
      fontFamily: fontFamily ?? textTheme.bodyMedium?.fontFamily,
    ),
    body: AppBodyStyles.build(
      fontFamily: fontFamily ?? textTheme.bodyMedium?.fontFamily,
    ),
  );

  static AppStyles getAppStyles(
    LanguageEnum languageEnum,
    TextTheme textTheme,
    Color textColor, {
    String? fontFamily,
  }) {
    final resolvedFontFamily = fontFamily ?? languageEnum.fontFamily;
    TextStyle resolve(TextStyle token) => AppTypography.resolve(
      token,
      fontFamily: resolvedFontFamily,
      color: textColor,
    );
    return AppStyles.fromTextTheme(
      textTheme: textTheme.copyWith(
        displayLarge: resolve(AppTypography.hero),
        displayMedium: resolve(AppTypography.amountLarge),
        displaySmall: resolve(AppTypography.amount),
        headlineLarge: resolve(AppTypography.pageLarge),
        headlineMedium: resolve(AppTypography.pageStatus),
        headlineSmall: resolve(AppTypography.pageTitle),
        titleLarge: resolve(AppTypography.sectionTitle),
        titleMedium: resolve(AppTypography.sectionCompact),
        titleSmall: resolve(AppTypography.cardTitle),
        labelLarge: resolve(AppTypography.button),
        labelMedium: resolve(AppTypography.tab),
        labelSmall: resolve(AppTypography.tag),
        bodyLarge: resolve(AppTypography.bodyLarge),
        bodyMedium: resolve(AppTypography.body),
        bodySmall: resolve(AppTypography.caption),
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
    display1: AppTypography.resolve(
      AppTypography.metric,
      fontFamily: fontFamily,
    ),
    display2: AppTypography.resolve(AppTypography.hero, fontFamily: fontFamily),
    display3: AppTypography.resolve(
      AppTypography.articleTitle,
      fontFamily: fontFamily,
    ),
    heading1: AppTypography.resolve(
      AppTypography.pageLarge,
      fontFamily: fontFamily,
    ),
    heading2: AppTypography.resolve(
      AppTypography.pageTitle,
      fontFamily: fontFamily,
    ),
    heading3: AppTypography.resolve(
      AppTypography.sectionTitle,
      fontFamily: fontFamily,
    ),
    heading4: AppTypography.resolve(
      AppTypography.modalTitle,
      fontFamily: fontFamily,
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
    featureBold: AppTypography.resolve(
      AppTypography.button,
      fontFamily: fontFamily,
    ),
    featureAccent: AppTypography.resolve(
      AppTypography.selectedValue,
      fontFamily: fontFamily,
    ),
    featureEmphasis: AppTypography.resolve(
      AppTypography.phonePrefix,
      fontFamily: fontFamily,
    ),
    featureStandard: AppTypography.resolve(
      AppTypography.bodyLarge,
      fontFamily: fontFamily,
    ),
    highlightBold: AppTypography.resolve(
      AppTypography.cardSection,
      fontFamily: fontFamily,
    ),
    highlightAccent: AppTypography.resolve(
      AppTypography.sectionCompact,
      fontFamily: fontFamily,
    ),
    highlightEmphasis: AppTypography.resolve(
      AppTypography.phonePrefix,
      fontFamily: fontFamily,
    ),
    highlightStandard: AppTypography.resolve(
      AppTypography.bodyLarge,
      fontFamily: fontFamily,
    ),
    contentBold: AppTypography.resolve(
      AppTypography.cardTitle,
      fontFamily: fontFamily,
    ),
    contentAccent: AppTypography.resolve(
      AppTypography.contentAccent,
      fontFamily: fontFamily,
    ),
    contentEmphasis: AppTypography.resolve(
      AppTypography.accountOption,
      fontFamily: fontFamily,
    ),
    contentRegular: AppTypography.resolve(
      AppTypography.body,
      fontFamily: fontFamily,
    ),
    captionAccent: AppTypography.resolve(
      AppTypography.tab,
      fontFamily: fontFamily,
    ),
    captionEmphasis: AppTypography.resolve(
      AppTypography.statusBar,
      fontFamily: fontFamily,
    ),
    captionRegular: AppTypography.resolve(
      AppTypography.caption,
      fontFamily: fontFamily,
    ),
    fotonoteAccent: AppTypography.resolve(
      AppTypography.tag,
      fontFamily: fontFamily,
    ),
    fotonoteEmphasis: AppTypography.resolve(
      AppTypography.quickAction,
      fontFamily: fontFamily,
    ),
    fotonoteRegular: AppTypography.resolve(
      AppTypography.meta,
      fontFamily: fontFamily,
    ),
  );
}
