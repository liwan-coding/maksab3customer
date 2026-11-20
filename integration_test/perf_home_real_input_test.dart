// Home scroll measured with REAL touch input: the test only records frames;
// the swipes come from the host through Android's input pipeline
// (`adb shell input swipe`), like a finger. tester.fling injects synthetic
// events in a burst, which itself causes a slow frame per fling.
//
// Host side: start the drive, wait for "PERF_READY" in logcat, then send swipes
// for ~30 s (see docs/PERFORMANCE_PLAN.md, Phase 0).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sixam_mart/features/dashboard/screens/main_screen.dart';
import 'package:sixam_mart/main.dart' as app;

void main() {
  final IntegrationTestWidgetsFlutterBinding binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  // The live test binding swallows real device touches by default.
  binding.shouldPropagateDevicePointerEvents = true;

  testWidgets('home feed scroll, real input', semanticsEnabled: false, (WidgetTester tester) async {
    app.main();

    final Finder homeScrolls = find.descendant(of: find.byType(MainScreen), matching: find.byType(CustomScrollView));
    final Stopwatch sw = Stopwatch()..start();
    while (homeScrolls.evaluate().isEmpty) {
      if (sw.elapsed > const Duration(seconds: 60)) throw TestFailure('home never appeared');
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(const Duration(seconds: 6));

    // Proof the swipes really scrolled: sample the feed's offset.
    final ScrollPosition position = tester.state<ScrollableState>(
      find.descendant(of: homeScrolls.first, matching: find.byType(Scrollable)).first,
    ).position;
    double maxOffset = 0;
    double travelled = 0;
    double last = position.pixels;

    await binding.watchPerformance(() async {
      debugPrint('PERF_READY');
      for (int i = 0; i < 160; i++) {
        await tester.pump(const Duration(milliseconds: 200));
        travelled += (position.pixels - last).abs();
        last = position.pixels;
        if (position.pixels > maxOffset) maxOffset = position.pixels;
      }
    }, reportKey: 'home_scroll_real_input');

    binding.reportData!['home_scroll_real_input_offsets'] = <String, dynamic>{
      'max_offset_px': maxOffset.round(),
      'travelled_px': travelled.round(),
    };
  });
}
