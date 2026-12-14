import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/widgets/custom_app_bar.dart';
import 'package:sixam_mart/common/widgets/footer_view.dart';
import 'package:sixam_mart/common/widgets/menu_drawer.dart';
import 'package:sixam_mart/features/category/controllers/category_controller.dart';
import 'package:sixam_mart/features/item/domain/models/item_model.dart';
import 'package:sixam_mart/common/widgets/featured_store_card.dart';
import 'package:sixam_mart/common/widgets/food_item_card.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/features/store/domain/models/store_model.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

enum _CatFilter { items, stores }

class CategoryItemScreen extends StatefulWidget {
  final String? categoryID;
  final String categoryName;
  const CategoryItemScreen({super.key, required this.categoryID, required this.categoryName});

  @override
  CategoryItemScreenState createState() => CategoryItemScreenState();
}

class CategoryItemScreenState extends State<CategoryItemScreen> {
  _CatFilter _selectedFilter = _CatFilter.items;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchTextController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    final CategoryController controller = Get.find<CategoryController>();
    controller.getSubCategoryList(widget.categoryID);
    controller.getCategoryStoreList(widget.categoryID, 1, controller.type, false);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchTextController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch(CategoryController controller) {
    if (controller.isSearching) {
      _searchTextController.clear();
      _searchFocusNode.unfocus();
    }
    controller.toggleSearch();
    if (controller.isSearching) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocusNode.requestFocus());
    }
  }

  void _submitSearch(CategoryController controller, String query) {
    controller.searchData(query, _resolveCategoryId(controller), controller.type);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels < _scrollController.position.maxScrollExtent - 100) return;
    final CategoryController controller = Get.find<CategoryController>();
    if (controller.isLoading) return;

    if (_selectedFilter == _CatFilter.items) {
      if (controller.categoryItemList == null) return;
      final int pageSize = ((controller.pageSize ?? 0) / 10).ceil();
      if (controller.offset >= pageSize) return;
      if (kDebugMode) print('end of the page (items)');
      controller.showBottomLoader();
      controller.getCategoryItemList(
        _resolveCategoryId(controller),
        controller.offset + 1, controller.type, false,
      );
    } else {
      if (controller.categoryStoreList == null) return;
      final int pageSize = ((controller.restPageSize ?? 0) / 10).ceil();
      if (controller.offset >= pageSize) return;
      if (kDebugMode) print('end of the page (stores)');
      controller.showBottomLoader();
      controller.getCategoryStoreList(
        _resolveCategoryId(controller),
        controller.offset + 1, controller.type, false,
      );
    }
  }

  String? _resolveCategoryId(CategoryController controller) {
    if (controller.subCategoryIndex == 0 || controller.subCategoryList == null) {
      return widget.categoryID;
    }
    return controller.subCategoryList![controller.subCategoryIndex].id.toString();
  }

  void _selectFilter(_CatFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() => _selectedFilter = filter);
    final CategoryController controller = Get.find<CategoryController>();
    final bool isStore = filter == _CatFilter.stores;
    controller.setRestaurant(isStore);
    if (controller.isSearching) {
      controller.searchData(
        controller.searchText, _resolveCategoryId(controller), controller.type,
      );
    } else {
      if (isStore) {
        controller.getCategoryStoreList(_resolveCategoryId(controller), 1, controller.type, false);
      } else {
        controller.getCategoryItemList(_resolveCategoryId(controller), 1, controller.type, false);
      }
    }
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  bool get _showRestaurantText => Get.find<SplashController>().configModel?.moduleConfig?.module?.showRestaurantText ?? false;
  String get _itemsLabel => _showRestaurantText ? 'foods'.tr : 'items'.tr;
  String get _storesLabel => _showRestaurantText ? 'restaurants'.tr : 'stores'.tr;

  Color _pageColor(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? context.appColors.background : context.appColors.card;
  }

  @override
  Widget build(BuildContext context) {
    final Color pageColor = _pageColor(context);

    return GetBuilder<CategoryController>(builder: (catController) {
      // Read-only here, so no defensive copy: List.from allocated a fresh list of
      // every loaded item and store on each rebuild, and this list is paginated well
      // past a hundred entries.
      final List<Item> items = (catController.isSearching
          ? catController.searchItemList : catController.categoryItemList) ?? const <Item>[];
      final List<Store> stores = (catController.isSearching
          ? catController.searchStoreList : catController.categoryStoreList) ?? const <Store>[];

      final bool itemsReady = catController.isSearching
          ? catController.searchItemList != null
          : catController.categoryItemList != null;
      final bool storesReady = catController.isSearching
          ? catController.searchStoreList != null
          : catController.categoryStoreList != null;

      return PopScope(
        canPop: !catController.isSearching,
        onPopInvokedWithResult: (didPop, result) async {
          if (!didPop && catController.isSearching) {
            _toggleSearch(catController);
          }
        },
        child: Scaffold(
          backgroundColor: pageColor,
          appBar: CustomAppBar(
            title: widget.categoryName,
            backButton: true,
            showCart: true,
            type: catController.type,
            isSearchActive: catController.isSearching,
            onSearchTap: () => _toggleSearch(catController),
            onBackPressed: () {
              if (catController.isSearching) {
                _toggleSearch(catController);
              } else {
                Get.back();
              }
            },
            onVegFilterTap: (String type) {
              if (catController.isSearching) {
                catController.searchData(
                  _searchTextController.text, _resolveCategoryId(catController), type,
                );
              } else if (catController.isStore) {
                catController.getCategoryStoreList(_resolveCategoryId(catController), 1, type, true);
              } else {
                catController.getCategoryItemList(_resolveCategoryId(catController), 1, type, true);
              }
            },
          ),
          endDrawer: const MenuDrawer(),
          endDrawerEnableOpenDragGesture: false,
          body: SafeArea(
            bottom: false,
            child: ResponsiveHelper.isDesktop(context)
                ? Center(child: SizedBox(
                    width: Dimensions.webMaxWidth,
                    child: SingleChildScrollView(child: FooterView(child: _buildContent(
                      context: context,
                      controller: catController,
                      items: items, stores: stores,
                      itemsReady: itemsReady, storesReady: storesReady,
                      pageColor: pageColor,
                      asSlivers: false,
                    ))),
                  ))
                : _buildContent(
                    context: context,
                    controller: catController,
                    items: items, stores: stores,
                    itemsReady: itemsReady, storesReady: storesReady,
                    pageColor: pageColor,
                    asSlivers: true,
                  ),
          ),
        ),
      );
    });
  }

  Widget _buildContent({
    required BuildContext context,
    required CategoryController controller,
    required List<Item> items,
    required List<Store> stores,
    required bool itemsReady,
    required bool storesReady,
    required Color pageColor,
    required bool asSlivers,
  }) {
    final Widget filterBar = _CatTypeFilterBar(
      selected: _selectedFilter,
      count: _selectedFilter == _CatFilter.items ? items.length : stores.length,
      itemsLabel: _itemsLabel,
      storesLabel: _storesLabel,
      onSelected: _selectFilter,
      // The active tab's list is still null on first load — show a shimmer for the
      // count instead of a misleading "0".
      isLoading: _selectedFilter == _CatFilter.items ? !itemsReady : !storesReady,
    );

    final Widget searchBar = _CategorySearchBar(
      controller: _searchTextController,
      focusNode: _searchFocusNode,
      onSubmitted: (String query) => _submitSearch(controller, query),
      onClear: () => _toggleSearch(controller),
    );

    // Only show the sub-category strip when there is at least one sub-category
    // to choose from — otherwise it would render an empty fixed-height band.
    final bool showSubCategoryBar = !controller.isSearching
        && controller.subCategoryList != null
        && controller.subCategoryList!.isNotEmpty;
    final Widget subCategoryBar = showSubCategoryBar
        ? _SubCategoryStrip(controller: controller, parentCategoryID: widget.categoryID)
        : const SizedBox.shrink();

    final Widget paginationLoader = controller.isLoading ? const Padding(
      padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
      child: Center(child: CircularProgressIndicator.adaptive(strokeWidth: 2)),
    ) : const SizedBox.shrink();

    final bool showingItems = _selectedFilter == _CatFilter.items;

    if (!asSlivers) {
      // Desktop sits inside a SingleChildScrollView + FooterView, which cannot host
      // slivers — so this path keeps a Column. It shares the same tile widgets as the
      // sliver path, so only the virtualization differs.
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        if (controller.isSearching) searchBar else if (showSubCategoryBar) subCategoryBar,
        Container(color: pageColor, height: 56, child: filterBar),
        showingItems
            ? _buildItemsBox(context: context, items: items, itemsReady: itemsReady)
            : _buildStoresBox(context: context, stores: stores, storesReady: storesReady),
        paginationLoader,
      ]);
    }

    return CustomScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: <Widget>[
        if (controller.isSearching)
          SliverToBoxAdapter(child: searchBar)
        else if (showSubCategoryBar)
          SliverToBoxAdapter(child: subCategoryBar),
        SliverPersistentHeader(
          pinned: true,
          delegate: _PinnedHeaderDelegate(height: 56, child: filterBar),
        ),
        // A real sliver, not SliverToBoxAdapter(Column(...)): this list is paginated
        // by _onScroll and grows past a hundred entries, and a Column inside a box
        // adapter builds and lays out every one of them — images included — on every
        // rebuild. SliverList.builder only builds the viewport plus cache extent.
        showingItems
            ? _buildItemsSliver(context: context, items: items, itemsReady: itemsReady)
            : _buildStoresSliver(context: context, stores: stores, storesReady: storesReady),
        SliverToBoxAdapter(child: paginationLoader),
      ],
    );
  }

  static const EdgeInsets _listPadding = EdgeInsets.symmetric(
    horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault,
  );

  // Banner ratio 16:9 of the card, matching the restaurant covers on the home filters.
  double _storeImageHeight(BuildContext context) {
    final double cardWidth = _contentWidth(context);
    return (cardWidth * 9 / 16).clamp(190.0, 280.0);
  }

  double _contentWidth(BuildContext context) {
    return MediaQuery.sizeOf(context).width.clamp(0, Dimensions.webMaxWidth).toDouble()
        - (Dimensions.paddingSizeDefault * 2);
  }

  int _itemColumns(BuildContext context) {
    final double contentWidth = _contentWidth(context);
    if (contentWidth >= 900) return 4;
    if (contentWidth >= 560) return 3;
    return 2;
  }

  Widget _productRow({required List<Item> items, required int row, required int columns}) {
    return Row(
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
    );
  }

  Widget _buildItemsSliver({required BuildContext context, required List<Item> items, required bool itemsReady}) {
    if (!itemsReady) {
      return const SliverToBoxAdapter(child: _LoadingPlaceholder());
    }
    if (items.isEmpty) {
      return SliverToBoxAdapter(child: _EmptyView(message: 'no_category_item_found'.tr));
    }
    final int columns = _itemColumns(context);
    final int rowCount = (items.length / columns).ceil();
    return SliverPadding(
      padding: _listPadding,
      sliver: SliverList.builder(
        itemCount: rowCount,
        itemBuilder: (BuildContext context, int row) => Padding(
          padding: EdgeInsets.only(bottom: row == rowCount - 1 ? 0 : Dimensions.paddingSizeSmall),
          child: _productRow(items: items, row: row, columns: columns),
        ),
      ),
    );
  }

  Widget _buildStoresSliver({required BuildContext context, required List<Store> stores, required bool storesReady}) {
    if (!storesReady) {
      return const SliverToBoxAdapter(child: _LoadingPlaceholder(isStore: true));
    }
    if (stores.isEmpty) {
      return SliverToBoxAdapter(
        child: _EmptyView(message: _showRestaurantText ? 'no_category_restaurant_found'.tr : 'no_category_store_found'.tr),
      );
    }
    final double imageHeight = _storeImageHeight(context);
    return SliverPadding(
      padding: _listPadding,
      sliver: SliverList.builder(
        itemCount: stores.length,
        itemBuilder: (BuildContext context, int index) => _StoreTile(
          store: stores[index], imageHeight: imageHeight, isLast: index == stores.length - 1,
        ),
      ),
    );
  }

  Widget _buildItemsBox({required BuildContext context, required List<Item> items, required bool itemsReady}) {
    if (!itemsReady) {
      return const _LoadingPlaceholder();
    }
    if (items.isEmpty) {
      return _EmptyView(message: 'no_category_item_found'.tr);
    }
    final int columns = _itemColumns(context);
    final int rowCount = (items.length / columns).ceil();
    return Padding(
      padding: _listPadding,
      child: Column(
        children: List<Widget>.generate(rowCount, (int row) => Padding(
          padding: EdgeInsets.only(bottom: row == rowCount - 1 ? 0 : Dimensions.paddingSizeSmall),
          child: _productRow(items: items, row: row, columns: columns),
        )),
      ),
    );
  }

  Widget _buildStoresBox({required BuildContext context, required List<Store> stores, required bool storesReady}) {
    if (!storesReady) {
      return const _LoadingPlaceholder(isStore: true);
    }
    if (stores.isEmpty) {
      return _EmptyView(message: _showRestaurantText ? 'no_category_restaurant_found'.tr : 'no_category_store_found'.tr);
    }
    final double imageHeight = _storeImageHeight(context);
    return Padding(
      padding: _listPadding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: List<Widget>.generate(
        stores.length,
        (int index) => _StoreTile(store: stores[index], imageHeight: imageHeight, isLast: index == stores.length - 1),
      )),
    );
  }
}

class _StoreTile extends StatelessWidget {
  final Store store;
  final double imageHeight;
  final bool isLast;

  const _StoreTile({required this.store, required this.imageHeight, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : Dimensions.paddingSizeLarge),
      child: FeaturedStoreCard(
        data: store,
        width: double.infinity,
        imageHeight: imageHeight,
        isQuick: false,
        isFeatured: false,
        showLogo: true,
        onTap: () => Get.toNamed(RouteHelper.getStoreRoute(
          id: store.id, page: 'item', slug: store.slug ?? '',
        )),
      ),
    );
  }
}

class _SubCategoryStrip extends StatelessWidget {
  final CategoryController controller;
  final String? parentCategoryID;

  const _SubCategoryStrip({required this.controller, required this.parentCategoryID});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: controller.subCategoryList!.length,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        itemBuilder: (BuildContext context, int index) {
          final bool isSelected = index == controller.subCategoryIndex;
          final Color primary = Theme.of(context).primaryColor;
          final BorderRadius radius = BorderRadius.circular(50);
          return Padding(
            padding: EdgeInsetsDirectional.only(end: index == controller.subCategoryList!.length - 1 ? 0 : Dimensions.paddingSizeSmall),
            child: Material(
              color: isSelected ? primary : context.appColors.surfaceMuted,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: () => controller.setSubCategoryIndex(index, parentCategoryID),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeDefault,
                    vertical: Dimensions.paddingSizeSmall,
                  ),
                  child: Center(child: Text(
                    controller.subCategoryList![index].name ?? '',
                    style: robotoMedium.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  )),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategorySearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  const _CategorySearchBar({required this.controller, required this.focusNode, required this.onSubmitted, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final Color borderColor = Theme.of(context).disabledColor.withValues(alpha: 0.18);
    final Color hintColor = Theme.of(context).disabledColor;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeSmall,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge + Dimensions.radiusDefault),
          border: Border.all(color: borderColor),
        ),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: TextInputAction.search,
          onSubmitted: onSubmitted,
          style: robotoRegular.copyWith(
            fontSize: Dimensions.fontSizeDefault,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'search'.tr,
            hintStyle: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: hintColor),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault,
              vertical: Dimensions.paddingSizeDefault,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeSmall),
              child: Icon(Icons.search, size: 20, color: hintColor),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: GestureDetector(
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(right: Dimensions.paddingSizeDefault),
                child: Icon(Icons.close, size: 20, color: hintColor),
              ),
            ),
            suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        ),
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

class _CatTypeFilterBar extends StatelessWidget {
  final _CatFilter selected;
  final int count;
  final String itemsLabel;
  final String storesLabel;
  final ValueChanged<_CatFilter> onSelected;
  final bool isLoading;

  const _CatTypeFilterBar({
    required this.selected, required this.count, required this.itemsLabel, required this.storesLabel, required this.onSelected,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bar = isDark ? context.appColors.background : context.appColors.card;
    final Color divider = context.appColors.border;
    final List<(_CatFilter, String)> tabs = <(_CatFilter, String)>[
      (_CatFilter.items, itemsLabel),
      (_CatFilter.stores, storesLabel),
    ];

    return Material(
      color: bar,
      child: Column(children: <Widget>[
        Expanded(child: Row(children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault,
              vertical: Dimensions.paddingSizeSmall,
            ),
            child: isLoading
                ? Shimmer(
                    duration: const Duration(seconds: 1),
                    interval: const Duration(milliseconds: 500),
                    color: Theme.of(context).cardColor,
                    child: const _ShimmerBox(width: 70, height: 12),
                  )
                : Text(
                    '$count ${selected == _CatFilter.items ? itemsLabel : storesLabel}',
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
              child: Row(children: List<Widget>.generate(tabs.length, (int index) {
                final (_CatFilter filter, String label) = tabs[index];
                return Padding(
                  padding: EdgeInsetsDirectional.only(start: index == 0 ? 0 : Dimensions.paddingSizeSmall),
                  child: _CatFilterChip(
                    label: label,
                    isSelected: filter == selected,
                    onTap: () => onSelected(filter),
                  ),
                );
              })),
            ),
          ),
        ])),
        Container(height: 1, color: divider),
      ]),
    );
  }
}

class _CatFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CatFilterChip({required this.label, required this.isSelected, required this.onTap});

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
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault,
              vertical: 8,
            ),
            child: Text(
              label,
              style: robotoBold.copyWith(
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

class _LoadingPlaceholder extends StatelessWidget {
  final bool isStore;
  const _LoadingPlaceholder({this.isStore = false});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      duration: const Duration(seconds: 1),
      interval: const Duration(milliseconds: 500),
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
            : Column(
                children: List<Widget>.generate(3, (int index) => Padding(
                  padding: EdgeInsets.only(bottom: index == 2 ? 0 : Dimensions.paddingSizeDefault),
                  child: const Row(children: <Widget>[
                    Expanded(child: _ItemShimmerCard()),
                    SizedBox(width: Dimensions.paddingSizeDefault),
                    Expanded(child: _ItemShimmerCard()),
                  ]),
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
      AspectRatio(
        aspectRatio: 1,
        child: _ShimmerBox(radius: Dimensions.radiusLarge),
      ),
      SizedBox(height: Dimensions.paddingSizeDefault),
      _ShimmerBox(width: 90, height: 12),
      SizedBox(height: Dimensions.paddingSizeSmall),
      _ShimmerBox(width: 70, height: 12),
      SizedBox(height: Dimensions.paddingSizeSmall),
      _ShimmerBox(width: 48, height: 14),
    ]);
  }
}

/// Cover plus the name and meta lines under a restaurant card.
class _StoreShimmerBlock extends StatelessWidget {
  const _StoreShimmerBlock();

  @override
  Widget build(BuildContext context) {
    return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
      _ShimmerBox(height: 190, radius: Dimensions.radiusLarge),
      SizedBox(height: Dimensions.paddingSizeSmall),
      _ShimmerBox(width: 180, height: 16),
      SizedBox(height: Dimensions.paddingSizeExtraSmall),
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
