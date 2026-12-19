import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/theme/app_colors.dart';
import 'package:one11_group/core/theme/app_theme.dart';

void main() {
  test('Figma surfaces retain readable semantic foreground roles', () {
    for (final (colors, surface, card, foreground, muted) in [
      (AppColors.light, 0xFFFFFFFF, 0xFFF3F4F6, 0xFF0E0F12, 0xFF4B4D55),
      (AppColors.dark, 0xFF2C2C2A, 0xFF3D3D3B, 0xFFFAF8F2, 0xFFB4B3AC),
    ]) {
      expect(colors.surface, Color(surface));
      expect(colors.surfaceContainerLow, Color(card));
      expect(colors.onSurface, Color(foreground));
      expect(colors.muted, Color(muted));
      expect(colors.primary, const Color(0xFFE7BD05));
      expect(colors.onPrimary, const Color(0xFF1A1408));
      for (final (foreground, background) in [
        (colors.onSurface, colors.surface),
        (colors.onPrimary, colors.primary),
        (colors.onSuccessContainer, colors.successContainer),
        (colors.onWarningContainer, colors.warningContainer),
        (colors.onErrorContainer, colors.errorContainer),
        (colors.onInfoContainer, colors.infoContainer),
        (colors.muted, colors.surface),
        (colors.muted, colors.surfaceContainer),
        (colors.accountSupportingText, colors.accountCardSurface),
        (colors.accentText, colors.accountCardSurface),
      ]) {
        final a = foreground.computeLuminance();
        final b = background.computeLuminance();
        final ratio = a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('AppColors is a ColorScheme and copyWith retains custom colors', () {
    final original = AppColors.getAppColors(brightness: Brightness.light);
    final ColorScheme materialScheme = original;
    expect(materialScheme, isA<AppColors>());
    final copied = original.copyWith(primary: original.gold600);
    expect(copied, isA<AppColors>());
    expect(copied.primary, const Color(0xFFD1AA02));
    expect(copied.muted, original.muted);
    expect(copied.info, original.info);
    expect(copied.gold500, original.gold500);
    expect(original.primary, const Color(0xFFE7BD05));
  });

  test(
    'typed colors preserve Material interpolation and active-mode custom colors',
    () {
      final light = ThemeData(colorScheme: AppColors.light);
      final dark = ThemeData(colorScheme: AppColors.dark);
      final middle = ThemeData.lerp(light, dark, 0.5);
      expect(middle.colors, isA<AppColors>());
      expect(middle.colors.surface, middle.colorScheme.surface);
      expect(middle.colors.onSurface, middle.colorScheme.onSurface);
      expect(middle.colors.primary, middle.colorScheme.primary);
      final active = AppColors.getAppColors(brightness: middle.brightness);
      expect(middle.colors.warning, active.warning);
      expect(middle.colors.info, active.info);
      expect(middle.colors.gold500, const Color(0xFFE7BD05));
      expect(light.colors.surface, const Color(0xFFFFFFFF));
      expect(dark.colors.surface, const Color(0xFF2C2C2A));
    },
  );
}
