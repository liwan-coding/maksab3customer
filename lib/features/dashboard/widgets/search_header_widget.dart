import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sixam_mart/features/dashboard/widgets/quick_filters_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/search_widget.dart';
import 'package:sixam_mart/util/dimensions.dart';

class SearchAndQuickFilterWidget extends StatelessWidget {
  /// Search block only. MainScreen pins the explore-restaurant filter to this,
  /// so it stays put when the shortcut row below it grows.
  static const double searchOnlyHeight = 80;
  static const double topFilterHeight = Dimensions.paddingSizeDefault + QuickFiltersWidget.rowHeight;
  static const double height = searchOnlyHeight + topFilterHeight;
  final bool isPinned;
  final bool showQuickFilters;
  final double topFilterScrollOutOffset;
  final bool isHomeModule;
  // When pinned, draws a bottom divider + soft shadow so the sticky header reads as
  // a separate section from the scrolling content below.
  final bool showBottomDivider;
  // Optional override of the quick-filter pills (e.g. the service module passes
  // its own). When null, the default food filters + food navigation are used.
  final List<FoodModuleQuickFilterItem>? quickFilterItems;
  final void Function(FoodModuleQuickFilterItem item)? onQuickFilterTap;

  const SearchAndQuickFilterWidget({super.key, required this.isPinned, this.showQuickFilters = true, this.topFilterScrollOutOffset = 0, this.isHomeModule = false,
    this.showBottomDivider = false, this.quickFilterItems, this.onQuickFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasQuickFilters = showQuickFilters && (quickFilterItems == null || quickFilterItems!.isNotEmpty);
    final double activeTopFilterHeight = hasQuickFilters ? topFilterHeight : 0;
    final double pinnedTopFilterScrollOutOffset = topFilterScrollOutOffset.clamp(0, activeTopFilterHeight).toDouble();
    final double visibleTopFilterHeight = activeTopFilterHeight - pinnedTopFilterScrollOutOffset;

    return SizedBox(
      height: (hasQuickFilters ? height : searchOnlyHeight) - pinnedTopFilterScrollOutOffset,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: showBottomDivider
              ? Border(bottom: BorderSide(color: Theme.of(context).disabledColor.withValues(alpha: 0.15), width: 1))
              : null,
          boxShadow: showBottomDivider
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))]
              : null,
        ),
        child: Center(
          child: Container(
            width: Dimensions.webMaxWidth,
            padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Dimensions.paddingSizeDefault,
                    Dimensions.paddingSizeDefault + 7,
                    Dimensions.paddingSizeDefault,
                    0,
                  ),
                  child: SearchNewWidget(isPinnedStyle: isPinned, isHomeModule: isHomeModule),
                ),
                if(hasQuickFilters)
                  SizedBox(
                    height: visibleTopFilterHeight,
                    child: ClipRect(
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          Positioned(
                            top: -pinnedTopFilterScrollOutOffset,
                            left: 0,
                            right: 0,
                            child: SizedBox(
                              height: topFilterHeight,
                              child: Column(
                                children: [
                                  const SizedBox(height: Dimensions.paddingSizeDefault),
                                  quickFilterItems == null
                                      ? const QuickFiltersWidget()
                                      : QuickFiltersWidget(items: quickFilterItems!, onItemTap: onQuickFilterTap),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The in-feed copy of the search header, hidden (size kept) while the pinned
/// copy shows. It listens to [pinned] itself so a pin change rebuilds only this
/// header, not the whole feed. A null [pinned] means never pinned.
class InFeedSearchHeader extends StatelessWidget {
  final ValueListenable<bool>? pinned;
  final Widget child;
  const InFeedSearchHeader({super.key, required this.pinned, required this.child});

  @override
  Widget build(BuildContext context) {
    final ValueListenable<bool>? pinned = this.pinned;
    if (pinned == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: pinned,
      child: child,
      builder: (context, isPinned, child) => Visibility(
        visible: !isPinned, maintainSize: true, maintainState: true, maintainAnimation: true, child: child!,
      ),
    );
  }
}
