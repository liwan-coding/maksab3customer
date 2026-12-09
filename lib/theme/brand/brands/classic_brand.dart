import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/brand/brand_config.dart';

/// The look the app shipped with before the redesign. Kept as a reference
/// brand and a quick way to compare: `--dart-define=BRAND=classic`.
abstract final class ClassicBrand {
  static const String id = 'classic';
  static const String appName = '6amMart';
  static const String fontFamily = 'IBM Plex Sans Arabic';
  static const String logoAsset = 'assets/image/logo.png';

  static const double radiusSmall = 5;
  static const double radiusMedium = 8;
  static const double radiusDefault = 10;
  static const double radiusLarge = 15;
  static const double radiusExtraLarge = 20;

  static const BrandPalette light = BrandPalette(
    primary: Color(0xFF039D55),
    secondary: Color(0xFF1ED7AA),
    background: Color(0xFFF5F5F5),
    card: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFEFEF),
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0xFF9F9F9F),
    textHint: Color(0xFF9F9F9F),
    border: Color(0xFFE0E0E0),
    divider: Color(0xFFA0A4A8),
    shadow: Color(0x08000000),
    success: Color(0xFF03B158),
    warning: Color(0xFFFF8F00),
    error: Color(0xFFE84D4F),
    info: Color(0xFF2B95FF),
    offer: Color(0xFFE84D4F),
    rating: Color(0xFF039D55),
  );

  static const BrandPalette dark = BrandPalette(
    primary: Color(0xFF54B46B),
    secondary: Color(0xFF009F67),
    background: Color(0xFF191A26),
    card: Color(0xFF30313C),
    surfaceMuted: Color(0xFF121212),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA2A7AD),
    textHint: Color(0xFFBEBEBE),
    border: Color(0xFF3A3B46),
    divider: Color(0xFFA0A4A8),
    shadow: Color(0x08FFFFFF),
    success: Color(0xFF03B158),
    warning: Color(0xFFFF8F00),
    error: Color(0xFFDD3135),
    info: Color(0xFF2B95FF),
    offer: Color(0xFFDD3135),
    rating: Color(0xFF54B46B),
  );
}
