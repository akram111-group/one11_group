import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../data/models/enum/languages_enum.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'dimensions.dart';
import 'text_styles.dart';

abstract final class AppTheme {
  static ThemeData get light => provideThemeData(
    language: LanguageEnum.english,
    brightness: Brightness.light,
  );
  static ThemeData get dark => provideThemeData(
    language: LanguageEnum.english,
    brightness: Brightness.dark,
  );

  static ThemeData provideThemeData({
    required LanguageEnum language,
    required Brightness brightness,
  }) {
    final colors = AppColors.getAppColors(brightness: brightness);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      fontFamily: language.fontFamily,
    );
    final styles = AppStyles.getAppStyles(
      language,
      base.textTheme,
      colors.onSurface,
    );
    final dimensions = AppDimens.getDimensions();
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card.r),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field.r),
      borderSide: BorderSide(color: colors.outline),
    );
    final inputTheme = InputDecorationTheme(
      constraints: BoxConstraints(minHeight: AppDimens.fieldMinHeight.h),
      filled: true,
      fillColor: colors.surfaceContainer,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      errorBorder: border.copyWith(borderSide: BorderSide(color: colors.error)),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: colors.error, width: 2),
      ),
      contentPadding: EdgeInsetsDirectional.symmetric(
        horizontal: dimensions.fieldInset.w,
        vertical: dimensions.spacing14.h,
      ),
      hintStyle: styles.input.copyWith(color: colors.muted),
      errorMaxLines: 4,
    );
    return base.copyWith(
      textTheme: styles,
      primaryTextTheme: styles,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        titleTextStyle: styles.titleLarge,
        systemOverlayStyle: brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: shape,
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: inputTheme,
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: inputTheme,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          minimumSize: Size(0, 58.h),
          padding: EdgeInsets.symmetric(
            horizontal: dimensions.spacing24.w,
            vertical: dimensions.spacing16.h,
          ),
          shape: const StadiumBorder(),
          textStyle: styles.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.onSurface,
          minimumSize: Size(0, 58.h),
          side: BorderSide(color: colors.primary),
          shape: const StadiumBorder(),
          textStyle: styles.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.onSurface,
          textStyle: styles.labelLarge,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog.r),
        ),
        titleTextStyle: styles.titleLarge,
        contentTextStyle: styles.bodyLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.inverseSurface,
        contentTextStyle: styles.bodyMedium?.copyWith(
          color: colors.onInverseSurface,
        ),
        shape: shape,
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant),
      listTileTheme: ListTileThemeData(
        shape: shape,
        selectedColor: colors.primary,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.onSurface,
        unselectedLabelColor: colors.onSurfaceVariant,
        labelStyle: styles.labelMedium,
        indicatorColor: colors.primary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: colors.onSurface,
        unselectedItemColor: colors.onSurfaceVariant,
        backgroundColor: colors.surface,
        type: BottomNavigationBarType.fixed,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension ThemeExtensions on ThemeData {
  AppDimens get dimensions => AppDimens.getDimensions();
  AppStyles get textStyles => textTheme is AppStyles
      ? textTheme as AppStyles
      : AppStyles.fromTextTheme(textTheme: textTheme);
  AppColors get colors => AppColors.fromColorScheme(colorScheme);
}
