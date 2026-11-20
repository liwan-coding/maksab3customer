import 'dart:ui';

import 'package:flutter/material.dart';

/// App-wide scroll behaviour.
///
/// Android uses the glow overscroll indicator instead of the Material 3 stretch:
/// the stretch renders the whole scroll view into an offscreen layer and runs a
/// shader over it, which measured as a ~20 ms raster frame every time a list hit
/// its top or bottom (17 visible hitches in an 18-swipe home scroll vs 0 without).
/// Other platforms keep their defaults (iOS bounces via its scroll physics).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {PointerDeviceKind.mouse, PointerDeviceKind.touch};

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    if (getPlatform(context) == TargetPlatform.android) {
      return GlowingOverscrollIndicator(
        axisDirection: details.direction,
        color: Theme.of(context).colorScheme.secondary,
        child: child,
      );
    }
    return super.buildOverscrollIndicator(context, child, details);
  }
}
