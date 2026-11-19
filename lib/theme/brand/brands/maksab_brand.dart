import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/brand/brand_config.dart';

/// Maksab: deep emerald for actions, saffron for highlights, cool neutral
/// surfaces so food photography carries the colour.
abstract final class MaksabBrand {
  static const String id = 'maksab';
  static const String appName = 'Maksab';

  /// Must be declared under `fonts:` in pubspec.yaml.
  static const String fontFamily = 'DMSans';
  static const String logoAsset = 'assets/image/logo.png';

  static const double radiusSmall = 6;
  static const double radiusMedium = 10;
  static const double radiusDefault = 12;
  static const double radiusLarge = 16;
  static const double radiusExtraLarge = 24;

  static const BrandPalette light = BrandPalette(
    primary: Color(0xFF0E7C66),
    secondary: Color(0xFFFFB020),
    background: Color(0xFFF3F4F6),
    card: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECEEF1),
    headerTint: Color(0xFFE4F0EC),
    textPrimary: Color(0xFF16181D),
    textSecondary: Color(0xFF6B7280),
    textHint: Color(0xFF9CA3AF),
    border: Color(0xFFE5E7EB),
    divider: Color(0xFFE5E7EB),
    shadow: Color(0x0F101828),
    success: Color(0xFF16A34A),
    warning: Color(0xFFF59E0B),
    error: Color(0xFFE5484D),
    info: Color(0xFF2563EB),
    offer: Color(0xFFEA580C),
    rating: Color(0xFF15803D),
  );

  static const BrandPalette dark = BrandPalette(
    primary: Color(0xFF19A88A),
    secondary: Color(0xFFFFB020),
    background: Color(0xFF0F1115),
    card: Color(0xFF1A1D23),
    surfaceMuted: Color(0xFF242830),
    headerTint: Color(0xFF14231F),
    textPrimary: Color(0xFFF3F4F6),
    textSecondary: Color(0xFF9CA3AF),
    textHint: Color(0xFF6B7280),
    border: Color(0xFF2E333B),
    divider: Color(0xFF2E333B),
    shadow: Color(0x33000000),
    success: Color(0xFF22C55E),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
    offer: Color(0xFFFB923C),
    rating: Color(0xFF22C55E),
  );
}
