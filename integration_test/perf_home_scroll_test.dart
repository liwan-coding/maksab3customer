// Performance baseline: home feed scroll.
//
// Run on a real device in profile mode (see docs/PERFORMANCE_PLAN.md, Phase 0):
//   flutter drive --profile --no-dds --keep-app-running \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/perf_home_scroll_test.dart -d <device>
//
// Assumes the app on the device is already past onboarding with a saved
// address. --keep-app-running matters: without it flutter drive uninstalls the
// app when done, which wipes that state.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sixam_mart/features/dashboard/screens/main_screen.dart';
import 'package:sixam_mart/main.dart' as app;

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 60)}) async {
  final Stopwatch sw = Stopwatch()..start();
  while (sw.elapsed < timeout) {
    // Can't pumpAndSettle: the home screen has perpetual animations.
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out after $timeout waiting for $finder');
}

void main() {
  final IntegrationTestWidgetsFlutterBinding binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  // semanticsEnabled: false — the test harness otherwise builds the accessibility
  // tree every frame, which users without an accessibility service never pay.
  testWidgets('home feed scroll', semanticsEnabled: false, (WidgetTester tester) async {
    final Stopwatch launch = Stopwatch()..start();
    app.main();

    // Wait on the plain finder: `.first` throws while nothing matches yet.
    final Finder homeScrolls = find.descendant(of: find.byType(MainScreen), matching: find.byType(CustomScrollView));
    await _pumpUntilFound(tester, homeScrolls);
    final Finder homeScroll = homeScrolls.first;
    // Warm process (test harness already running), so this measures
    // main() -> home visible: Firebase/DI init, splash network work, routing.
    binding.reportData = <String, dynamic>{
      'startup': <String, dynamic>{'main_to_home_ms': launch.elapsedMilliseconds},
    };
    // Let the first burst of home API calls land before measuring.
    await tester.pump(const Duration(seconds: 6));

    await binding.watchPerformance(() async {
      for (int i = 0; i < 12; i++) {
        await tester.fling(homeScroll, const Offset(0, -700), 2500);
        await tester.pump(const Duration(milliseconds: 1200));
      }
    }, reportKey: 'home_scroll_down');

    await binding.watchPerformance(() async {
      for (int i = 0; i < 6; i++) {
        await tester.fling(homeScroll, const Offset(0, 900), 3500);
        await tester.pump(const Duration(milliseconds: 1000));
      }
    }, reportKey: 'home_scroll_up');
  });
}
