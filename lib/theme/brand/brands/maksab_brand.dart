import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/brand/brand_config.dart';

/// Maksab: reddish orange for actions, turquoise for the secondary accent.
/// Light washes keep the previous shade step (primary at alpha 30 over the
/// card in light mode, alpha 25 over the background in dark mode).
abstract final class MaksabBrand {
  static const String id = 'maksab';
  static const String appName = 'Maksab';

  /// Must be declared under `fonts:` in pubspec.yaml.
  static const String fontFamily = 'IBM Plex Sans Arabic';

  /// Transparent wordmark. The square and splash plates live beside it.
  static const String logoAsset = 'assets/image/maksab/logo.png';

  static const double radiusSmall = 6;
  static const double radiusMedium = 10;
  static const double radiusDefault = 12;
  static const double radiusLarge = 16;
  static const double radiusExtraLarge = 24;

  /// Official brand colours.
  static const Color primary = Color(0xFFFF3D00);
  static const Color secondary = Color(0xFF00979B);

  static const BrandPalette light = BrandPalette(
    primary: primary,
    // White on #FF3D00 is only 3.55:1. Near-black ink clears the 4.5:1
    // button-label bar the palette test already requires.
    onPrimary: Color(0xFF16181D),
    secondary: secondary,
    background: Color(0xFFF3F4F6),
    card: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECEEF1),
    // primary @ alpha 30 over white — the same wash as the old #E4F0EC.
    headerTint: Color(0xFFFFE8E1),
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
    // Same hue, lifted by the old light→dark step (+0.108 lightness) so the
    // orange still reads on the dark surfaces. #F9683D.
    primary: Color(0xFFF9683D),
    onPrimary: Color(0xFF16181D),
    secondary: secondary,
    background: Color(0xFF0F1115),
    card: Color(0xFF1A1D23),
    surfaceMuted: Color(0xFF242830),
    // dark primary @ alpha 25 over the dark background — the same wash as #14231F.
    headerTint: Color(0xFF261A19),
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
