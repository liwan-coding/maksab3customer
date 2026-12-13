import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/features/dashboard/screens/dashboard_screen.dart';
import 'package:sixam_mart/features/home/screens/all_stores_screen.dart';
import 'package:sixam_mart/features/offer/offer_screen.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

class QuickFiltersWidget extends StatelessWidget {
  /// Tile height. [SearchAndQuickFilterWidget] reserves this plus the gap
  /// above the row, so the sticky header and the in-feed copy stay aligned.
  static const double rowHeight = 72;
  static const double tileWidth = 168;

  /// Slice of the next card left in view so the row reads as scrollable.
  static const double nextCardPeek = 40;

  final bool? isPadding;
  final List<FoodModuleQuickFilterItem> items;
  // When provided, overrides the built-in food navigation so other modules
  // (e.g. service) can own their filter taps.
  final void Function(FoodModuleQuickFilterItem item)? onItemTap;

  const QuickFiltersWidget({
    super.key,
    this.isPadding = false,
    this.onItemTap,
    this.items = const [
      FoodModuleQuickFilterItem(titleKey: 'offers', image: Images.offerImage),
      FoodModuleQuickFilterItem(titleKey: 'express_delivery', image: Images.expressDelivery),
      FoodModuleQuickFilterItem(titleKey: 'top_rated', icon: Icons.workspace_premium_rounded),
      FoodModuleQuickFilterItem(titleKey: 'nearby', image: Images.nearByIcon),
    ],
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: rowHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double tileWidth = quickFilterTileWidth(
            viewport: constraints.maxWidth,
            itemCount: items.length,
          );
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(width: Dimensions.paddingSizeSmall),
            itemBuilder: (context, index) {
              final FoodModuleQuickFilterItem item = items[index];
              final EdgeInsetsDirectional edgePadding = index == 0
                  ? const EdgeInsetsDirectional.only(start: 16)
                  : index == items.length - 1
                      ? const EdgeInsetsDirectional.only(end: 16)
                      : EdgeInsetsDirectional.zero;
              return Padding(
                padding: (isPadding ?? false) ? edgePadding : EdgeInsets.zero,
                child: _QuickFilterCard(
                  item: item,
                  width: tileWidth,
                  onTap: () => onItemTap != null ? onItemTap!(item) : _handleTap(context, item),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _handleTap(BuildContext context, FoodModuleQuickFilterItem item) {
    switch(item.titleKey) {
      case 'offers':
        // Switch the dashboard to its Offers tab in place (navbar stays visible
        // and the Offers tab highlights). Fall back to pushing the screen when
        // this widget is rendered outside the dashboard.
        if (!DashboardScreenState.switchToTab(context, DashboardScreenState.offersPageIndex)) {
          Get.to(() => const OfferScreen());
        }
        break;
      case 'express_delivery':
        Get.to(() => const AllStoresScreen());
        break;
      case 'top_rated':
        Get.to(() => const AllStoresScreen(mode: AllStoresMode.topRated));
        break;
      case 'nearby':
        Get.to(() => const AllStoresScreen(mode: AllStoresMode.nearBy));
        break;
      default:
        // Other filters are tappable for visual affordance but have no action wired yet.
        break;
    }
  }
}

class _QuickFilterCard extends StatelessWidget {
  final FoodModuleQuickFilterItem item;
  final double width;
  final VoidCallback onTap;

  const _QuickFilterCard({required this.item, required this.width, required this.onTap});

  static const double _plateSize = 48;

  @override
  Widget build(BuildContext context) {
    final Color accent = _accentFor(context);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color wash = accent.withValues(alpha: isDark ? 0.22 : 0.14);
    final BorderRadius radius = BorderRadius.circular(Dimensions.radiusLarge);
    final String label = item.titleKey.tr;

    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: QuickFiltersWidget.rowHeight,
          child: Material(
            color: wash,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              splashColor: accent.withValues(alpha: 0.18),
              highlightColor: accent.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 12, 8),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                      ),
                      child: SizedBox(
                        width: _plateSize,
                        height: _plateSize,
                        child: item.image != null
                            ? Padding(
                                padding: const EdgeInsets.all(6),
                                child: Image.asset(
                                  item.image!,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                ),
                              )
                            : Icon(item.icon ?? Icons.tune_rounded, size: 26, color: accent),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                        style: robotoSemiBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                          height: 1.2,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Each shortcut keeps its own wash so the row can be scanned by colour,
  /// using brand roles rather than one shared chip style.
  Color _accentFor(BuildContext context) {
    if (item.color != null) {
      return item.color!;
    }
    switch (item.titleKey) {
      case 'offers':
        return context.appColors.offer;
      case 'express_delivery':
        return Theme.of(context).colorScheme.secondary;
      case 'top_rated':
        return context.appColors.warning;
      case 'nearby':
        return Theme.of(context).colorScheme.primary;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }
}

/// Width of one shortcut card.
///
/// Three or more shortcuts are sized so two cards are fully visible and the
/// next one is cut off by [QuickFiltersWidget.nextCardPeek]. A wide window
/// that would stretch the cards past a comfortable width shows more of them
/// in full and peeks the one after that. Two or fewer shortcuts keep
/// [QuickFiltersWidget.tileWidth].
double quickFilterTileWidth({required double viewport, required int itemCount}) {
  const double peek = QuickFiltersWidget.nextCardPeek;
  const double gap = Dimensions.paddingSizeSmall;
  const double pad = Dimensions.paddingSizeDefault;
  const double minTile = 136;
  const double maxTile = 210;
  const double design = QuickFiltersWidget.tileWidth;

  if (itemCount < 3 || !viewport.isFinite || viewport <= 0) {
    return design;
  }

  final int maxFull = itemCount - 1;
  for (int full = 2; full <= maxFull; full++) {
    final double raw = (viewport - pad - (gap * full) - peek) / full;
    if (raw <= maxTile || full == maxFull) {
      if (raw > maxTile) return design;
      return raw.clamp(minTile, maxTile).toDouble();
    }
  }
  return design;
}

class FoodModuleQuickFilterItem {
  final String? image;
  final String titleKey;
  final IconData? icon;
  final Color? color;

  const FoodModuleQuickFilterItem({
    this.image,
    required this.titleKey,
    this.icon,
    this.color,
  });
}
