import 'package:flutter/material.dart';

// White-labelling
// ---------------
// A brand is one file under `brands/` declaring an `abstract final class`
// with the members listed on `ActiveBrand` (`active_brand.dart`): identity,
// font, logo, corner radii and a light and dark [BrandPalette]. To add one,
// copy `brands/maksab_brand.dart`, change the values, add a branch for it in
// `active_brand.dart`, and build with `--dart-define=BRAND=<id>`.
//
// Every value is a `static const` because the app reads several of them in
// const expressions (`const BorderRadius`, notification channels), and Dart
// only allows a const expression to read a static const, not an object field.
//
// Widgets never read a brand directly. They read the [ThemeData] built from
// it (`light_theme.dart`, `dark_theme.dart`), the `AppColors` extension, or
// the `AppConstants` / `Dimensions` / `Images` values that point here.

/// Colours for one brightness. Each field is a role, not a hue, so a brand can
/// swap any value without a widget changing meaning.
@immutable
class BrandPalette {
  /// Main actions, selected states, links.
  final Color primary;
  /// Text and icons drawn on [primary].
  final Color onPrimary;
  /// Secondary accent: badges, highlights, gradients next to [primary].
  final Color secondary;

  /// Page background behind cards.
  final Color background;
  /// Cards, sheets, app bars.
  final Color card;
  /// Inputs, chips and wells that sit on a card.
  final Color surfaceMuted;
  /// Band behind the home header and module tabs, and the status bar above
  /// it. Null keeps the original look: [textSecondary] at 12% over [card].
  final Color? headerTint;

  final Color textPrimary;
  /// Supporting text and inactive icons. The legacy `disabledColor` slot is
  /// used this way across the app, so it maps here.
  final Color textSecondary;
  /// Placeholders and the quietest labels.
  final Color textHint;

  final Color border;
  final Color divider;
  final Color shadow;

  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  /// Discounts and offer tags.
  final Color offer;
  /// Star ratings.
  final Color rating;

  const BrandPalette({
    required this.primary,
    this.onPrimary = Colors.white,
    required this.secondary,
    required this.background,
    required this.card,
    required this.surfaceMuted,
    this.headerTint,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.border,
    required this.divider,
    required this.shadow,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.offer,
    required this.rating,
  });
}
