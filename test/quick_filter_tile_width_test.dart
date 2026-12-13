import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart/features/dashboard/widgets/quick_filters_widget.dart';
import 'package:sixam_mart/util/dimensions.dart';

void main() {
  const double pad = Dimensions.paddingSizeDefault;
  const double gap = Dimensions.paddingSizeSmall;
  const double peek = QuickFiltersWidget.nextCardPeek;

  double visibleSlice(double viewport, double tileWidth, int fullCards) {
    return viewport - pad - (tileWidth * fullCards) - (gap * fullCards);
  }

  test('phone widths leave a slice of the third shortcut in view', () {
    for (final double viewport in <double>[360, 390, 412, 430]) {
      final double width = quickFilterTileWidth(viewport: viewport, itemCount: 4);
      final double third = visibleSlice(viewport, width, 2);

      expect(third, greaterThanOrEqualTo(peek - 0.01), reason: 'viewport $viewport');
      expect(third, lessThan(width), reason: 'viewport $viewport');
    }
  });

  test('a wide window does not stretch shortcuts when every card fits', () {
    expect(
      quickFilterTileWidth(viewport: 800, itemCount: 4),
      QuickFiltersWidget.tileWidth,
    );
  });

  test('fewer than three shortcuts keep the design width', () {
    expect(quickFilterTileWidth(viewport: 390, itemCount: 2), QuickFiltersWidget.tileWidth);
    expect(quickFilterTileWidth(viewport: double.infinity, itemCount: 4), QuickFiltersWidget.tileWidth);
  });
}
