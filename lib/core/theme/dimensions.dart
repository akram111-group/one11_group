/// Figma UI spacing normalized to the 393 x 852 viewport.
class AppDimens {
  const AppDimens({
    required this.spacing2,
    required this.spacing4,
    required this.spacing8,
    required this.spacing12,
    required this.spacing16,
    required this.spacing20,
    required this.spacing24,
    required this.spacing32,
    this.spacing6 = 6,
    this.spacing10 = 10,
    this.spacing14 = 14,
    this.spacing18 = 18,
    this.spacing28 = 28,
    this.spacing36 = 36,
    this.spacing40 = 40,
    this.spacing44 = 44,
    this.spacing48 = 48,
    this.spacing64 = 64,
  });

  static const double designWidth = 393;
  static const double designHeight = 852;
  static const fieldMinHeight = 56;

  final int spacing2;
  final int spacing4;
  final int spacing6;
  final int spacing8;
  final int spacing10;
  final int spacing12;
  final int spacing14;
  final int spacing16;
  final int spacing18;
  final int spacing20;
  final int spacing24;
  final int spacing28;
  final int spacing32;
  final int spacing36;
  final int spacing40;
  final int spacing44;
  final int spacing48;
  final int spacing64;

  int get pageInset => spacing24;
  int get compactPageInset => spacing20;
  int get fieldInset => spacing16;
  int get fieldGap => spacing12;
  int get cardInset => spacing14;
  int get modalInset => spacing20;

  static AppDimens getDimensions() => const AppDimens(
    spacing2: 2,
    spacing4: 4,
    spacing8: 8,
    spacing12: 12,
    spacing16: 16,
    spacing20: 20,
    spacing24: 24,
    spacing32: 32,
  );
}
