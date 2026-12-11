import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart/features/store/store_menu_tab.dart';

void main() {
  const double anchor = 180;

  test('scrolling back above the menu selects the first chip', () {
    expect(
      activeStoreMenuTab(
        firstTab: 0,
        aboveMenu: true,
        anchor: anchor,
        sectionTops: const <MapEntry<int, double>>[
          MapEntry<int, double>(0, 900),
          MapEntry<int, double>(4, 40),
        ],
      ),
      0,
    );
  });

  test('a later section with a stale position cannot stay selected', () {
    // Header 0 has dropped back below the chips. Header 4 still reports the
    // position it had while it was on screen.
    expect(
      activeStoreMenuTab(
        firstTab: 0,
        aboveMenu: false,
        anchor: anchor,
        sectionTops: const <MapEntry<int, double>>[
          MapEntry<int, double>(4, -20),
          MapEntry<int, double>(0, 420),
          MapEntry<int, double>(2, 80),
        ],
      ),
      0,
    );
  });

  test('the last header that has reached the chips stays current', () {
    expect(
      activeStoreMenuTab(
        firstTab: 0,
        aboveMenu: false,
        anchor: anchor,
        sectionTops: const <MapEntry<int, double>>[
          MapEntry<int, double>(0, -640),
          MapEntry<int, double>(1, -180),
          MapEntry<int, double>(2, 120),
          MapEntry<int, double>(3, 540),
        ],
      ),
      2,
    );
  });

  test('no laid-out section keeps the current chip', () {
    expect(
      activeStoreMenuTab(
        firstTab: 0,
        aboveMenu: false,
        anchor: anchor,
        sectionTops: const <MapEntry<int, double>>[],
      ),
      isNull,
    );
  });
}
