/// Which category chip is current while the restaurant menu scrolls.
///
/// [sectionTops] maps a tab index to that section header's distance from the
/// top of the screen. Headers are read in tab order. The active chip is the
/// last header that has reached [anchor]. The walk stops at the first header
/// still below that line, so a later section with a stale on-screen position
/// cannot stay selected after the menu is scrolled back up.
int? activeStoreMenuTab({
  required int firstTab,
  required bool aboveMenu,
  required double anchor,
  required List<MapEntry<int, double>> sectionTops,
}) {
  if (aboveMenu) return firstTab;
  if (sectionTops.isEmpty) return null;

  final List<MapEntry<int, double>> ordered =
      List<MapEntry<int, double>>.of(sectionTops)..sort(
        (MapEntry<int, double> a, MapEntry<int, double> b) =>
            a.key.compareTo(b.key),
      );

  int active = firstTab;
  for (final MapEntry<int, double> entry in ordered) {
    if (entry.value > anchor) break;
    active = entry.key;
  }
  return active;
}
