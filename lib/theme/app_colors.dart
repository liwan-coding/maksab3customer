import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/brand/brand_config.dart';

/// Semantic colours that [ThemeData] has no slot for. Read them with
/// `context.appColors.offer` rather than hard-coding a hex value, so a
/// white-label brand can change them in one place.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color card;
  final Color surfaceMuted;
  final Color headerTint;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color border;
  final Color success;
  final Color warning;
  final Color info;
  final Color offer;
  final Color rating;

  const AppColors({
    required this.background,
    required this.card,
    required this.surfaceMuted,
    required this.headerTint,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.border,
    required this.success,
    required this.warning,
    required this.info,
    required this.offer,
    required this.rating,
  });

  factory AppColors.fromPalette(BrandPalette p) => AppColors(
    background: p.background,
    card: p.card,
    surfaceMuted: p.surfaceMuted,
    headerTint: p.headerTint ?? Color.alphaBlend(p.textSecondary.withAlpha(30), p.card),
    textPrimary: p.textPrimary,
    textSecondary: p.textSecondary,
    textHint: p.textHint,
    border: p.border,
    success: p.success,
    warning: p.warning,
    info: p.info,
    offer: p.offer,
    rating: p.rating,
  );

  @override
  AppColors copyWith({
    Color? background, Color? card, Color? surfaceMuted, Color? headerTint, Color? textPrimary, Color? textSecondary,
    Color? textHint, Color? border, Color? success, Color? warning, Color? info, Color? offer, Color? rating,
  }) => AppColors(
    background: background ?? this.background,
    card: card ?? this.card,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    headerTint: headerTint ?? this.headerTint,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textHint: textHint ?? this.textHint,
    border: border ?? this.border,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    info: info ?? this.info,
    offer: offer ?? this.offer,
    rating: rating ?? this.rating,
  );

  // Value equality so ThemeData == holds across rebuilds and Theme.of
  // dependents aren't notified when nothing changed.
  @override
  bool operator ==(Object other) => identical(this, other) || other is AppColors
      && background == other.background && card == other.card && surfaceMuted == other.surfaceMuted
      && headerTint == other.headerTint && textPrimary == other.textPrimary && textSecondary == other.textSecondary
      && textHint == other.textHint && border == other.border && success == other.success
      && warning == other.warning && info == other.info && offer == other.offer && rating == other.rating;

  @override
  int get hashCode => Object.hash(background, card, surfaceMuted, headerTint, textPrimary, textSecondary,
      textHint, border, success, warning, info, offer, rating);

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      headerTint: Color.lerp(headerTint, other.headerTint, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      offer: Color.lerp(offer, other.offer, t)!,
      rating: Color.lerp(rating, other.rating, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
