import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/app_theme_builder.dart';
import 'package:sixam_mart/theme/brand/active_brand.dart';

// Built once; see light_theme.dart.
final ThemeData _dark = buildAppTheme(
  fontFamily: ActiveBrand.fontFamily,
  palette: ActiveBrand.dark,
  brightness: Brightness.dark,
);

/// Dark theme for the active brand. [color] overrides the brand primary.
ThemeData dark({Color? color}) => color == null ? _dark : buildAppTheme(
  fontFamily: ActiveBrand.fontFamily,
  palette: ActiveBrand.dark,
  brightness: Brightness.dark,
  primaryOverride: color,
);
