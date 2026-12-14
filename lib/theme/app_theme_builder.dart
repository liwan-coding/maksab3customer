import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/theme/brand/brand_config.dart';

/// Builds [ThemeData] from a brand palette. Light and dark share this so the
/// two stay in step; only the palette and a few surface tints differ.
///
/// The legacy slots are kept with the meaning widgets already give them:
/// `disabledColor` is secondary text, `hintColor` is placeholder text,
/// `colorScheme.surface` is the page background behind cards.
ThemeData buildAppTheme({
  required String fontFamily,
  required BrandPalette palette,
  required Brightness brightness,
  Color? primaryOverride,
}) {
  final bool isDark = brightness == Brightness.dark;
  final Color primary = primaryOverride ?? palette.primary;
  // Light pages use the white card. The old gray lived on palette.background
  // and stayed on screen until the theme was built again.
  final Color page = isDark ? palette.background : palette.card;

  final ColorScheme base = isDark ? const ColorScheme.dark() : const ColorScheme.light();
  final ColorScheme colorScheme = base.copyWith(
    primary: primary,
    onPrimary: palette.onPrimary,
    secondary: palette.secondary,
    onSecondary: palette.onPrimary,
    tertiary: primary,
    surface: page,
    onSurface: palette.textPrimary,
    surfaceBright: palette.surfaceMuted,
    error: palette.error,
    onError: Colors.white,
    outline: palette.border,
    outlineVariant: palette.divider,
  );

  return ThemeData(
    fontFamily: fontFamily,
    brightness: brightness,
    colorScheme: colorScheme,
    primaryColor: primary,
    secondaryHeaderColor: palette.secondary,
    disabledColor: palette.textSecondary,
    hintColor: palette.textHint,
    // Material 3 defaults to InkSparkle on Android: a runtime shader whose
    // first frame on every touch-down (each scroll gesture starts on a card)
    // costs a ~20 ms raster frame. InkRipple looks native and is cheap.
    splashFactory: InkRipple.splashFactory,
    scaffoldBackgroundColor: page,
    cardColor: palette.card,
    shadowColor: palette.shadow,
    dividerColor: palette.divider,
    textTheme: TextTheme(
      bodyLarge: TextStyle(color: palette.textPrimary),
      bodyMedium: TextStyle(color: isDark ? palette.textPrimary.withValues(alpha: 0.85) : palette.textPrimary),
      bodySmall: TextStyle(color: palette.textSecondary),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: primary)),
    popupMenuTheme: PopupMenuThemeData(color: palette.card, surfaceTintColor: palette.card),
    dialogTheme: DialogThemeData(surfaceTintColor: isDark ? Colors.white10 : palette.card),
    floatingActionButtonTheme: FloatingActionButtonThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(500))),
    bottomAppBarTheme: BottomAppBarThemeData(
      surfaceTintColor: isDark ? Colors.black : palette.card, height: 60,
      padding: const EdgeInsets.symmetric(vertical: 5),
    ),
    dividerTheme: DividerThemeData(thickness: isDark ? 0.5 : 0.4, color: palette.divider),
    tabBarTheme: const TabBarThemeData(dividerColor: Colors.transparent),
    extensions: [AppColors.fromPalette(palette).copyWith(background: page)],
  );
}
