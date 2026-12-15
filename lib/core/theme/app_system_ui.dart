import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Theme fallback for native bars. Screens with image headers can override
/// the status-bar appearance without changing bottom safe-area layout.
abstract final class AppSystemUi {
  static SystemUiOverlayStyle forSurface(Color surface) {
    final darkSurface =
        ThemeData.estimateBrightnessForColor(surface) == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: darkSurface ? Brightness.light : Brightness.dark,
      statusBarBrightness: darkSurface ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: surface,
      systemNavigationBarDividerColor: surface,
      systemNavigationBarIconBrightness: darkSurface
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }
}
