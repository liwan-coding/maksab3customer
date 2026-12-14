import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/widgets/custom_app_bar.dart';
import 'package:sixam_mart/common/widgets/menu_drawer.dart';
import 'package:sixam_mart/common/widgets/not_logged_in_screen.dart';
import 'package:sixam_mart/features/favourite/controllers/favourite_controller.dart';
import 'package:sixam_mart/features/item/domain/models/item_model.dart';
import 'package:sixam_mart/common/widgets/featured_store_card.dart';
import 'package:sixam_mart/common/widgets/food_item_card.dart';
import 'package:sixam_mart/features/service_module/common/models/service_provider_model.dart';
import 'package:sixam_mart/features/service_module/provider_details/widgets/provider_service_item_widget.dart';
import 'package:sixam_mart/features/service_module/service_home/domain/models/service_model.dart';
import 'package:sixam_mart/features/service_module/service_home/widgets/service_verified_provider_card_widget.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/features/store/domain/models/store_model.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

enum _FavFilter { items, restaurants }

int _favItemColumns(BuildContext context) {
  final double contentWidth = MediaQuery.sizeOf(context).width.clamp(0, Dimensions.webMaxWidth).toDouble()
      - (Dimensions.paddingSizeDefault * 2);
  if (contentWidth >= 900) return 4;
  if (contentWidth >= 560) return 3;
  return 2;
}

double _favStoreCoverHeight(BuildContext context) {
  final double cardWidth = MediaQuery.sizeOf(context).width - (Dimensions.paddingSizeDefault * 2);
  return (cardWidth * 9 / 16).clamp(190.0, 280.0);
}

class FavouriteScreen extends StatefulWidget {
  final Function()? onBackPressed;
  const FavouriteScreen({super.key, this.onBackPressed});

  @override
  FavouriteScreenState createState() => FavouriteScreenState();
}

class FavouriteScreenState extends State<FavouriteScreen> {
  _FavFilter _selectedFilter = _FavFilter.items;

  @override
  void initState() {
    super.initState();
    _initCall();
  }

  void _initCall() {
    if (AuthHelper.isLoggedIn()) {
      Get.find<FavouriteController>().getFavouriteList();
    }
  }

  void _selectFilter(_FavFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() => _selectedFilter = filter);
  }

  bool get _showRestaurantText => Get.find<SplashController>().configModel?.moduleConfig?.module?.showRestaurantText ?? false;

  bool get _isServiceModule => Get.find<SplashController>().module?.moduleType == AppConstants.service;

  String get _itemsLabel => _isServiceModule ? 'services'.tr : (_showRestaurantText ? 'foods'.tr : 'items'.tr);
  String get _storesLabel => _isServiceModule ? 'providers'.tr : (_showRestaurantText ? 'restaurants'.tr : 'stores'.tr);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? context.appColors.background : context.appColors.card,
      appBar: CustomAppBar(title: 'favourite'.tr, backButton: true, onBackPressed: widget.onBackPressed),
      endDrawer: const MenuDrawer(),
      endDrawerEnableOpenDragGesture: false,
      body: AuthHelper.isLoggedIn()
          ? SafeArea(
              bottom: false,
              child: GetBuilder<FavouriteController>(builder: (controller) {
                final List<Item> items = (controller.wishItemList ?? const <Item?>[])
                    .where((Item? e) => e != null).cast<Item>().toList();
                final List<Store> stores = (controller.wishStoreList ?? const <Store?>[])
                    .where((Store? e) => e != null).cast<Store>().toList();
                final List<Service> services = (controller.wishServiceList ?? const <Service?>[])
                    .where((Service? e) => e != null).cast<Service>().toList();
                final List<ServiceProvider> providers = (controller.wishStoreList ?? const <Store?>[])
                    .where((Store? e) => e != null).map((Store? e) => ServiceProvider.fromStore(e!)).toList();

                final int primaryCount = _isServiceModule ? services.length : items.length;
                final int secondaryCount = _isServiceModule ? providers.length : stores.length;

                // The selected tab's wish list is still null on first load — show a
                // shimmer for the count instead of a misleading "0".
                final bool primaryLoading = _isServiceModule ? controller.wishServiceList == null : controller.wishItemList == null;
                final bool secondaryLoading = controller.wishStoreList == null;
                final bool countLoading = _selectedFilter == _FavFilter.items ? primaryLoading : secondaryLoading;

                return RefreshIndicator.adaptive(
                  onRefresh: () async {
                    await controller.getFavouriteList();
                  },
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: <Widget>[
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _PinnedHeaderDelegate(
                          height: 56,
                          child: _FavTypeFilterBar(
                            selected: _selectedFilter,
                            count: _selectedFilter == _FavFilter.items ? primaryCount : secondaryCount,
                            itemsLabel: _itemsLabel,
                            storesLabel: _storesLabel,
                            onSelected: _selectFilter,
                            isLoading: countLoading,
                          ),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _selectedFilter == _FavFilter.items
                            ? (_isServiceModule
                                ? _ServicesFavouriteView(isLoading: controller.wishServiceList == null, services: services)
                                : _buildItemsBody(context: context, controller: controller, items: items))
                            : (_isServiceModule
                                ? _ProvidersFavouriteView(isLoading: controller.wishStoreList == null, providers: providers)
                                : _buildRestaurantsBody(context: context, controller: controller, stores: stores)),
                      ),
                    ],
                  ),
                );
              }),
            )
          : NotLoggedInScreen(callBack: (value) {
              _initCall();
              setState(() {});
            }),
    );
  }

  Widget _buildItemsBody({required BuildContext context, required FavouriteController controller, required List<Item> items}) {
    if (controller.wishItemList == null) {
      return const _LoadingPlaceholder(asProductGrid: true);
    }
    if (items.isEmpty) {
      return _EmptyView(message: 'no_wish_data_found'.tr);
    }
    final int columns = _favItemColumns(context);
    final int rowCount = (items.length / columns).ceil();
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeDefault,
      ),
      child: Column(
        children: List<Widget>.generate(rowCount, (int row) {
          return Padding(
            padding: EdgeInsets.only(bottom: row == rowCount - 1 ? 0 : Dimensions.paddingSizeSmall),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int column = 0; column < columns; column++) ...<Widget>[
                  if (column > 0) const SizedBox(width: Dimensions.paddingSizeDefault),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        final int index = row * columns + column;
                        if (index >= items.length) return const SizedBox.shrink();
                        return FoodItemCard(data: items[index], width: constraints.maxWidth, index: index);
                      },
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildRestaurantsBody({required BuildContext context, required FavouriteController controller, required List<Store> stores}) {
    if (controller.wishStoreList == null) {
      return const _LoadingPlaceholder(isStore: true);
    }
    if (stores.isEmpty) {
      return _EmptyView(message: 'no_wish_data_found'.tr);
    }

    final double imageHeight = _favStoreCoverHeight(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeDefault,
      ),
      child: Column(
        children: stores.map((Store store) {
          final bool isLast = identical(store, stores.last);
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : Dimensions.paddingSizeLarge),
            child: FeaturedStoreCard(
              data: store,
              width: double.infinity,
              imageHeight: imageHeight,
              isQuick: false,
              showLogo: true,
              onTap: () => Get.toNamed(RouteHelper.getStoreRoute(
                id: store.id, page: 'item', slug: store.slug ?? '',
              )),
            ),
          );
        }).toList(),
      ),
    );
  }

}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _PinnedHeaderDelegate({required this.child, required this.height});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant _PinnedHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}

class _FavTypeFilterBar extends StatelessWidget {
  final _FavFilter selected;
  final int count;
  final String itemsLabel;
  final String storesLabel;
  final ValueChanged<_FavFilter> onSelected;
  final bool isLoading;

  const _FavTypeFilterBar({
    required this.selected, required this.count, required this.itemsLabel, required this.storesLabel, required this.onSelected,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final Color divider = context.appColors.border;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bar = isDark ? context.appColors.background : context.appColors.card;
    final List<(_FavFilter, String)> tabs = <(_FavFilter, String)>[
      (_FavFilter.items, itemsLabel),
      (_FavFilter.restaurants, storesLabel),
    ];

    return Material(
      color: bar,
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeDefault,
                    vertical: Dimensions.paddingSizeSmall,
                  ),
                  child: isLoading
                      ? Shimmer(
                          duration: const Duration(seconds: 2),
                          child: Container(
                            width: 70, height: 12,
                            decoration: BoxDecoration(
                              color: Theme.of(context).disabledColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                            ),
                          ),
                        )
                      : Text(
                          '$count ${selected == _FavFilter.items ? itemsLabel : storesLabel}',
                          style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: Theme.of(context).disabledColor,
                          ),
                        ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeDefault),
                    child: Row(
                      children: List<Widget>.generate(tabs.length, (index) {
                        final (_FavFilter filter, String label) = tabs[index];
                        return Padding(
                          padding: EdgeInsetsDirectional.only(start: index == 0 ? 0 : Dimensions.paddingSizeSmall),
                          child: _FavFilterChip(
                            label: label,
                            isSelected: filter == selected,
                            onTap: () => onSelected(filter),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: divider),
        ],
      ),
    );
  }
}

class _FavFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FavFilterChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final Color textColor = isSelected
        ? Colors.white
        : Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    final BorderRadius radius = BorderRadius.circular(50);

    return Material(
      color: isSelected ? primary : context.appColors.surfaceMuted,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: 8),
            child: Text(
              label,
              style: robotoSemiBold.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServicesFavouriteView extends StatelessWidget {
  final bool isLoading;
  final List<Service> services;
  const _ServicesFavouriteView({required this.isLoading, required this.services});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _LoadingPlaceholder();
    }
    if (services.isEmpty) {
      return _EmptyView(message: 'no_wish_data_found'.tr);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeDefault,
      ),
      child: Column(
        children: services.map((Service service) {
          final bool isLast = identical(service, services.last);
          return Container(
            margin: EdgeInsets.only(bottom: isLast ? 0 : Dimensions.paddingSizeDefault),
            padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(
              border: isLast ? null : Border(
                bottom: BorderSide(color: Theme.of(context).disabledColor.withValues(alpha: 0.18)),
              ),
            ),
            child: ProviderServiceItemWidget(service: service),
          );
        }).toList(),
      ),
    );
  }
}

class _ProvidersFavouriteView extends StatelessWidget {
  final bool isLoading;
  final List<ServiceProvider> providers;
  const _ProvidersFavouriteView({required this.isLoading, required this.providers});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _LoadingPlaceholder(isStore: true);
    }
    if (providers.isEmpty) {
      return _EmptyView(message: 'no_wish_data_found'.tr);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeDefault,
      ),
      child: Column(
        children: providers.map((ServiceProvider provider) {
          final bool isLast = identical(provider, providers.last);
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : Dimensions.paddingSizeDefault),
            child: ServiceVerifiedProviderCard(provider: provider, width: double.infinity),
          );
        }).toList(),
      ),
    );
  }
}

class _LoadingPlaceholder extends StatelessWidget {
  // Banner-style card placeholders (stores/providers), product-card grid
  // (favourite foods), or full-width rows (services).
  final bool isStore;
  final bool asProductGrid;
  const _LoadingPlaceholder({this.isStore = false, this.asProductGrid = false});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      duration: const Duration(seconds: 2),
      color: Theme.of(context).cardColor,
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: isStore
            ? Column(
                children: List<Widget>.generate(3, (int index) => Padding(
                  padding: EdgeInsets.only(bottom: index == 2 ? 0 : Dimensions.paddingSizeLarge),
                  child: const _StoreShimmerBlock(),
                )),
              )
            : asProductGrid
                ? Column(
                    children: List<Widget>.generate(3, (int index) => Padding(
                      padding: EdgeInsets.only(bottom: index == 2 ? 0 : Dimensions.paddingSizeSmall),
                      child: const Row(children: <Widget>[
                        Expanded(child: _ItemShimmerCard()),
                        SizedBox(width: Dimensions.paddingSizeDefault),
                        Expanded(child: _ItemShimmerCard()),
                      ]),
                    )),
                  )
                : Column(
                    children: List<Widget>.generate(6, (int index) => Padding(
                      padding: EdgeInsets.only(bottom: index == 5 ? 0 : Dimensions.paddingSizeLarge),
                      child: const _ItemShimmerRow(),
                    )),
                  ),
      ),
    );
  }
}

/// Grey placeholder box used as the base for the shimmer sweep.
class _ShimmerBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;
  const _ShimmerBox({this.width, this.height, this.radius = Dimensions.radiusSmall});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Square product placeholder, matching [FoodItemCard].
class _ItemShimmerCard extends StatelessWidget {
  const _ItemShimmerCard();

  @override
  Widget build(BuildContext context) {
    return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      AspectRatio(aspectRatio: 1, child: _ShimmerBox(radius: Dimensions.radiusLarge)),
      SizedBox(height: Dimensions.paddingSizeDefault),
      _ShimmerBox(width: 90, height: 12),
      SizedBox(height: Dimensions.paddingSizeSmall),
      _ShimmerBox(width: 70, height: 12),
      SizedBox(height: Dimensions.paddingSizeSmall),
      _ShimmerBox(width: 48, height: 14),
    ]);
  }
}

/// Mimics a full-width favourite service row (image + text lines).
class _ItemShimmerRow extends StatelessWidget {
  const _ItemShimmerRow();

  @override
  Widget build(BuildContext context) {
    return const Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      _ShimmerBox(width: 90, height: 90, radius: Dimensions.radiusDefault),
      SizedBox(width: Dimensions.paddingSizeDefault),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          _ShimmerBox(width: 160, height: 14),
          SizedBox(height: Dimensions.paddingSizeSmall),
          _ShimmerBox(width: 110, height: 12),
          SizedBox(height: Dimensions.paddingSizeSmall),
          _ShimmerBox(width: 70, height: 12),
          SizedBox(height: Dimensions.paddingSizeSmall),
          _ShimmerBox(width: 90, height: 14),
        ]),
      ),
    ]);
  }
}

/// Mimics a full-width favourite store/provider card (banner image + text lines).
class _StoreShimmerBlock extends StatelessWidget {
  const _StoreShimmerBlock();

  @override
  Widget build(BuildContext context) {
    return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      _ShimmerBox(height: 190, radius: Dimensions.radiusLarge),
      SizedBox(height: Dimensions.paddingSizeDefault),
      _ShimmerBox(width: 180, height: 14),
      SizedBox(height: Dimensions.paddingSizeSmall),
      _ShimmerBox(width: 120, height: 12),
    ]);
  }
}

class _EmptyView extends StatelessWidget {
  final String message;
  const _EmptyView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: robotoMedium.copyWith(
            fontSize: Dimensions.fontSizeDefault,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ),
    );
  }
}
