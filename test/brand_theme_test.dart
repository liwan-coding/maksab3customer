import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/theme/app_theme_builder.dart';
import 'package:sixam_mart/theme/brand/brand_config.dart';
import 'package:sixam_mart/theme/brand/brands/classic_brand.dart';
import 'package:sixam_mart/theme/brand/brands/maksab_brand.dart';

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance(), lb = b.computeLuminance();
  final double hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

ThemeData _build(BrandPalette p, Brightness b) => buildAppTheme(fontFamily: 'IBM Plex Sans Arabic', palette: p, brightness: b);

void main() {
  group('the classic brand reproduces the theme the app shipped with', () {
    test('light', () {
      final ThemeData t = _build(ClassicBrand.light, Brightness.light);
      expect(t.primaryColor, const Color(0xFF039D55));
      expect(t.colorScheme.primary, const Color(0xFF039D55));
      expect(t.secondaryHeaderColor, const Color(0xFF1ED7AA));
      expect(t.disabledColor, const Color(0xFF9F9F9F));
      expect(t.hintColor, const Color(0xFF9F9F9F));
      expect(t.cardColor, Colors.white);
      expect(t.colorScheme.surface, const Color(0xFFF5F5F5));
      expect(t.colorScheme.surfaceBright, const Color(0xFFEFEFEF));
      expect(t.colorScheme.error, const Color(0xFFE84D4F));
    });

    test('dark', () {
      final ThemeData t = _build(ClassicBrand.dark, Brightness.dark);
      expect(t.primaryColor, const Color(0xFF54B46B));
      expect(t.secondaryHeaderColor, const Color(0xFF009F67));
      expect(t.disabledColor, const Color(0xFFA2A7AD));
      expect(t.hintColor, const Color(0xFFBEBEBE));
      expect(t.cardColor, const Color(0xFF30313C));
      expect(t.colorScheme.surface, const Color(0xFF191A26));
      expect(t.colorScheme.error, const Color(0xFFDD3135));
    });

    test('header band and status bar keep the grey MainScreen used to compute', () {
      for (final (BrandPalette p, Brightness b) in [(ClassicBrand.light, Brightness.light), (ClassicBrand.dark, Brightness.dark)]) {
        final ThemeData t = _build(p, b);
        expect(t.extension<AppColors>()!.headerTint, Color.alphaBlend(t.disabledColor.withAlpha(30), t.cardColor));
      }
    });
  });

  test('Maksab uses the official brand colours and the same wash step', () {
    expect(MaksabBrand.light.primary, const Color(0xFFFF3D00));
    expect(MaksabBrand.light.secondary, const Color(0xFF00979B));
    expect(MaksabBrand.dark.secondary, const Color(0xFF00979B));
    expect(MaksabBrand.light.headerTint, const Color(0xFFFFE8E1));
    expect(MaksabBrand.dark.headerTint, const Color(0xFF261A19));
    expect(MaksabBrand.light.onPrimary, Colors.white);
    expect(MaksabBrand.dark.onPrimary, Colors.white);
  });

  test('Maksab sets its own header tint', () {
    expect(_build(MaksabBrand.light, Brightness.light).extension<AppColors>()!.headerTint, MaksabBrand.light.headerTint);
    expect(_build(MaksabBrand.dark, Brightness.dark).extension<AppColors>()!.headerTint, MaksabBrand.dark.headerTint);
  });

  group('every legacy slot widgets read is filled from the palette', () {
    for (final (String name, BrandPalette p, Brightness b) in [
      ('maksab light', MaksabBrand.light, Brightness.light),
      ('maksab dark', MaksabBrand.dark, Brightness.dark),
    ]) {
      test(name, () {
        final ThemeData t = _build(p, b);
        expect(t.brightness, b);
        expect(t.primaryColor, p.primary);
        expect(t.colorScheme.primary, p.primary);
        expect(t.colorScheme.tertiary, p.primary, reason: 'store_screen draws location links with tertiary');
        expect(t.disabledColor, p.textSecondary);
        expect(t.hintColor, p.textHint);
        expect(t.cardColor, p.card);
        expect(t.colorScheme.surface, p.background);
        expect(t.colorScheme.error, p.error);
        expect(t.textTheme.bodyLarge!.color, p.textPrimary);
        expect(t.extension<AppColors>()!.offer, p.offer);
      });
    }

    test('an explicit primary still wins over the brand', () {
      final ThemeData t = buildAppTheme(fontFamily: 'IBM Plex Sans Arabic', palette: MaksabBrand.light, brightness: Brightness.light, primaryOverride: Colors.purple);
      expect(t.primaryColor, Colors.purple);
      expect(t.colorScheme.primary, Colors.purple);
    });
  });

  group('the Maksab palette stays readable', () {
    for (final (String name, BrandPalette p) in [('light', MaksabBrand.light), ('dark', MaksabBrand.dark)]) {
      test(name, () {
        expect(_contrast(p.textPrimary, p.background), greaterThanOrEqualTo(7.0));
        expect(_contrast(p.textPrimary, p.card), greaterThanOrEqualTo(7.0));
        expect(_contrast(p.textSecondary, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.primary, p.card), greaterThanOrEqualTo(3.0), reason: 'primary icons and links on cards');
      });
    }

    test('button labels on the brand primary are white', () {
      expect(MaksabBrand.light.onPrimary, Colors.white);
      expect(MaksabBrand.dark.onPrimary, Colors.white);
    });
  });
}
