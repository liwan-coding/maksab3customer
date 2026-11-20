// Diagnostic: records the engine timeline for the same home scroll as
// perf_home_scroll_test.dart, to attribute slow frames (tracing adds overhead,
// so don't compare its frame times with the benchmark's).
//
//   flutter drive --profile --no-dds --keep-app-running --endless-trace-buffer \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/perf_home_trace_test.dart -d <device>
//
// Writes build/home_scroll_timeline.json (Chrome trace format: open in Perfetto).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sixam_mart/features/dashboard/screens/main_screen.dart';
import 'package:sixam_mart/main.dart' as app;

void main() {
  final IntegrationTestWidgetsFlutterBinding binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  // semanticsEnabled: false — the test harness otherwise builds the accessibility
  // tree every frame, which users without an accessibility service never pay.
  testWidgets('home feed scroll trace', semanticsEnabled: false, (WidgetTester tester) async {
    app.main();

    final Finder homeScrolls = find.descendant(of: find.byType(MainScreen), matching: find.byType(CustomScrollView));
    final Stopwatch sw = Stopwatch()..start();
    while (homeScrolls.evaluate().isEmpty) {
      if (sw.elapsed > const Duration(seconds: 60)) throw TestFailure('home never appeared');
      await tester.pump(const Duration(milliseconds: 200));
    }
    final Finder homeScroll = homeScrolls.first;
    await tester.pump(const Duration(seconds: 6));

    await binding.traceAction(() async {
      for (int i = 0; i < 12; i++) {
        await tester.fling(homeScroll, const Offset(0, -700), 2500);
        await tester.pump(const Duration(milliseconds: 1200));
      }
      for (int i = 0; i < 6; i++) {
        await tester.fling(homeScroll, const Offset(0, 900), 3500);
        await tester.pump(const Duration(milliseconds: 1000));
      }
    }, reportKey: 'home_scroll_timeline');
  });
}
