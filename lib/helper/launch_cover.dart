import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Keeps the system launch screen up until the app is ready to show a real page.
/// Flutter's own splash is never painted, so the phone does not flash a second logo.
abstract final class LaunchCover {
  static bool _held = false;

  static void hold(WidgetsBinding binding) {
    if (kIsWeb || _held) return;
    binding.deferFirstFrame();
    _held = true;
  }

  static void release() {
    if (!_held) return;
    _held = false;
    WidgetsBinding.instance.allowFirstFrame();
  }
}
