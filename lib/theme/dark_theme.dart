import 'package:flutter/material.dart';
import 'package:sixam_mart/theme/app_theme_builder.dart';
import 'package:sixam_mart/theme/brand/active_brand.dart';

/// Dark theme for the active brand. [color] overrides the brand primary.
ThemeData dark({Color? color}) => buildAppTheme(
  fontFamily: ActiveBrand.fontFamily,
  palette: ActiveBrand.dark,
  brightness: Brightness.dark,
  primaryOverride: color,
);
