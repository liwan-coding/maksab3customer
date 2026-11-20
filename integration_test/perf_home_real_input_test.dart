// Scroll measured with REAL touch input: the test only records frames; the
// swipes come from the host through Android's input pipeline
// (`adb shell input swipe`), like a finger. tester.fling injects synthetic
// events in a burst, which itself causes a slow frame per fling.
//
// Screen: --dart-define=PERF_SCREEN=home (default) | store | search
// Host side: tool/perf_real_swipes.sh <device> [screen]
// (starts the drive, waits for "PERF_READY" in logcat, then swipes for ~30 s).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sixam_mart/features/dashboard/screens/main_screen.dart';
import 'package:sixam_mart/features/store/controllers/store_controller.dart';
import 'package:sixam_mart/features/store/domain/models/store_model.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/main.dart' as app;

const String _screen = String.fromEnvironment('PERF_SCREEN', defaultValue: 'home');
const String _searchQuery = String.fromEnvironment('PERF_QUERY', defaultValue: 'a');

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final Stopwatch sw = Stopwatch()..start();
  while (sw.elapsed < duration) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// The vertical scrollable on the current route with the most content.
ScrollPosition? _mainVerticalPosition() {
  ScrollPosition? best;
  for (final Element e in find.byType(Scrollable).evaluate()) {
    final ScrollableState state = (e as StatefulElement).state as ScrollableState;
    if (state.position.axis != Axis.vertical || !state.position.hasContentDimensions) continue;
    if (!(ModalRoute.of(e)?.isCurrent ?? false)) continue;
    if (best == null || state.position.maxScrollExtent > best.maxScrollExtent) best = state.position;
  }
  return best;
}

void main() {
  final IntegrationTestWidgetsFlutterBinding binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  // The live test binding swallows real device touches by default.
  binding.shouldPropagateDevicePointerEvents = true;

  testWidgets('$_screen scroll, real input', semanticsEnabled: false, (WidgetTester tester) async {
    app.main();

    final Finder homeScrolls = find.descendant(of: find.byType(MainScreen), matching: find.byType(CustomScrollView));
    final Stopwatch sw = Stopwatch()..start();
    while (homeScrolls.evaluate().isEmpty) {
      if (sw.elapsed > const Duration(seconds: 60)) throw TestFailure('home never appeared');
      await tester.pump(const Duration(milliseconds: 200));
    }
    await _pumpFor(tester, const Duration(seconds: 6));

    if (_screen == 'store') {
      final StoreController storeController = Get.find<StoreController>();
      if (storeController.storeModel?.stores?.isNotEmpty != true) await storeController.getStoreList(1, false);
      final Store store = storeController.storeModel!.stores!.first;
      Get.toNamed(RouteHelper.getStoreRoute(id: store.id, page: 'store_new', slug: store.slug ?? ''));
      await _pumpFor(tester, const Duration(seconds: 8));
    } else if (_screen == 'search') {
      Get.toNamed(RouteHelper.getSearchRoute(queryText: _searchQuery));
      await _pumpFor(tester, const Duration(seconds: 8));
    }

    // Proof the swipes really scrolled: sample the screen's main list offset.
    final ScrollPosition? position = _mainVerticalPosition();
    debugPrint('PERF_ROUTE ${Get.currentRoute} offset=${position?.pixels} extent=${position?.maxScrollExtent}');
    if (position == null) throw TestFailure('no vertical scrollable on the $_screen screen');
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
    }, reportKey: '${_screen}_scroll_real_input');

    binding.reportData!['${_screen}_scroll_real_input_offsets'] = <String, dynamic>{
      'max_offset_px': maxOffset.round(),
      'max_scroll_extent_px': position.maxScrollExtent.round(),
      'travelled_px': travelled.round(),
    };
  });
}
