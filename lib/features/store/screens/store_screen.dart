import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:sixam_mart/common/widgets/back_to_top.dart';
import 'package:sixam_mart/common/widgets/closed_ribbon_badge.dart';
import 'package:sixam_mart/common/widgets/custom_button.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/common/widgets/food_item_card.dart';
import 'package:sixam_mart/common/widgets/footer_view.dart';
import 'package:sixam_mart/common/widgets/menu_drawer.dart';
import 'package:sixam_mart/common/widgets/paginated_list_view.dart';
import 'package:sixam_mart/common/widgets/store_header_banner_widget.dart';
import 'package:sixam_mart/common/widgets/web_item_view.dart';
import 'package:sixam_mart/common/widgets/web_item_widget.dart';
import 'package:sixam_mart/common/widgets/web_menu_bar.dart';
import 'package:sixam_mart/features/address/domain/models/address_model.dart';
import 'package:sixam_mart/features/bogo_offer/controllers/bogo_offer_controller.dart';
import 'package:sixam_mart/features/bogo_offer/domain/models/bogo_offer_model.dart';
import 'package:sixam_mart/features/bogo_offer/widgets/bogo_store_section_widget.dart';
import 'package:sixam_mart/features/bundle/controllers/bundle_controller.dart';
import 'package:sixam_mart/features/bundle/widgets/bundle_items_tab_section.dart';
import 'package:sixam_mart/features/bundle/widgets/bundle_store_section_widget.dart';
import 'package:sixam_mart/features/cart/controllers/cart_controller.dart';
import 'package:sixam_mart/features/cart/domain/models/all_carts_model.dart';
import 'package:sixam_mart/features/cart/screens/cart_screen.dart';
import 'package:sixam_mart/features/category/controllers/category_controller.dart';
import 'package:sixam_mart/features/checkout/controllers/checkout_controller.dart';
import 'package:sixam_mart/features/checkout/screens/checkout_screen.dart';
import 'package:sixam_mart/features/coupon/domain/models/coupon_model.dart' hide Store;
import 'package:sixam_mart/features/dashboard/widgets/bogo_offer_card_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/last_orders_section_widget.dart';
import 'package:sixam_mart/features/favourite/controllers/favourite_controller.dart';
import 'package:sixam_mart/features/happy_hour/controllers/happy_hour_controller.dart';
import 'package:sixam_mart/features/happy_hour/widgets/happy_hour_milestone_banner_widget.dart';
import 'package:sixam_mart/features/item/domain/models/item_model.dart';
import 'package:sixam_mart/features/order/controllers/order_controller.dart';
import 'package:sixam_mart/features/pro/controllers/pro_controller.dart';
import 'package:sixam_mart/features/pro/domain/models/pro_active_offer_model.dart';
import 'package:sixam_mart/features/pro/screens/subscription_plan_screen.dart';
import 'package:sixam_mart/features/pro/widgets/pro_plan_banner_widget.dart';
import 'package:sixam_mart/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/features/store/controllers/store_controller.dart';
import 'package:sixam_mart/features/store/domain/models/store_category_item_model.dart';
import 'package:sixam_mart/features/store/domain/models/store_model.dart';
import 'package:sixam_mart/features/store/store_menu_tab.dart';
import 'package:sixam_mart/features/store/widgets/bottom_add_to_cart_widget.dart';
import 'package:sixam_mart/features/store/widgets/coupon_clipper.dart';
import 'package:sixam_mart/features/store/widgets/filter_widget.dart';
import 'package:sixam_mart/features/store/widgets/store_bogo_offer_list_sheet.dart';
import 'package:sixam_mart/features/store/widgets/store_description_view_widget.dart';
import 'package:sixam_mart/features/store/widgets/store_screen_shimmer_widget.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/helper/module_helper.dart';
import 'package:sixam_mart/helper/price_converter.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/gaps.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';
import 'package:sliver_tools/sliver_tools.dart';

/// How far the cover continues behind the info card.
const double _storeCardOverlap = 72;

double _storeExpandedHeight(BuildContext context) {
  final double topPadding = MediaQuery.of(context).padding.top;
  final double bannerHeight = (MediaQuery.sizeOf(context).width / 2).clamp(160.0, 320.0);
  return bannerHeight - topPadding;
}

/// On-screen height of the cover, including the strip that sits behind the card.
/// SliverAppBar's max extent is the status-bar inset plus [expandedHeight].
double _storeCoverFullHeight(BuildContext context) {
  return MediaQuery.of(context).padding.top + _storeExpandedHeight(context) + _storeCardOverlap;
}

/// Matches the collapse fraction inside [_buildStoreSliverHeader].
/// SliverAppBar's max extent is the status-bar inset plus [expandedHeight].
double _storeHeaderCollapseT(BuildContext context, double scrollOffset) {
  final double topPadding = MediaQuery.of(context).padding.top;
  final double maxH = _storeExpandedHeight(context);
  final double minH = 52 + topPadding;
  final double maxExtent = topPadding + maxH;
  final double shrink = scrollOffset.clamp(0.0, math.max(0.0, maxExtent - minH));
  final double currentHeight = maxExtent - shrink;
  final double range = maxH - minH;
  if (range <= 0) return 1;
  return ((maxH - currentHeight) / range).clamp(0.0, 1.0);
}

class StoreScreen extends StatefulWidget {
  final Store? store;
  final bool fromModule;
  final String slug;
  final bool fromGlobalCart;
  final bool fromDeeplink;
  const StoreScreen({super.key,
    required this.store, required this.fromModule, this.slug = '', this.fromGlobalCart = false, this.fromDeeplink = false,
  });

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late final AutoScrollController scrollController = AutoScrollController(
    viewportBoundaryGetter: () => Rect.fromLTRB(0, _pinnedTopInset, 0, 0),
    axis: Axis.vertical,
    suggestedRowHeight: 150,
  );
  double _pinnedTopInset = 0;
  double _appBarBottom = 70;
  final GlobalKey _categoryTabsKey = GlobalKey();
  final Map<int, int> _tabToRowIndex = {0: 0, 1: 1};
  StoreCategoryItemModel? _rowsSource;
  List<_StoreRow> _rows = const <_StoreRow>[];
  final TextEditingController _searchController = TextEditingController();
  final Map<int, GlobalKey> categoryKeys = {};
  final GlobalKey _popularSectionKey = GlobalKey();
  final GlobalKey _bundleSectionKey = GlobalKey();
  final Map<int, double> _sectionOffsets = {};
  int _visibleTabSignature = -1;
  // Notifier, not setState: crossing the threshold rebuilds only the button.
  final ValueNotifier<bool> _showBackToTop = ValueNotifier(false);
  static const double _backToTopThreshold = 400;
  static const double _backToTopGap = 12;
  final ValueNotifier<double?> _backToTopTop = ValueNotifier(null);
  final ValueNotifier<int> _categoryScrollIndex = ValueNotifier(0);
  final GlobalKey _cartBarKey = GlobalKey();
  double _cartBarHeight = 0;
  bool _userClickedTab = false;
  int? _pendingTabIndex;
  double _lastScrollPixels = 0;
  bool _initialCategorySet = false;
  bool _sectionMeasureQueued = false;
  double? _categoryBarScrollSpace;
  bool _catalogRequested = false;

  @override
  void initState() {
    super.initState();
    initDataCall();
    if (widget.fromGlobalCart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openCartBottomSheet(widget.store?.id);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!ResponsiveHelper.isDesktop(context)) {
      _ensureCatalogLoaded();
    }
  }

  void _ensureCatalogLoaded() {
    if (_catalogRequested) return;
    final StoreController storeController = Get.find<StoreController>();
    final int? storeId = widget.store!.id ?? storeController.store?.id;
    if (storeId == null) return;
    _catalogRequested = true;
    storeController.getStoreCategoryItems(storeId, notify: false);
  }

  bool _hasBundlesFor(int? storeId) {
    if (storeId == null) return false;
    return Get.find<BundleController>().storeBundlesOf(storeId)?.isNotEmpty ?? false;
  }

  void _syncCartBarHeight() {
    if (!mounted) return;
    final RenderObject? box = _cartBarKey.currentContext?.findRenderObject();
    final double height = (box is RenderBox && box.hasSize) ? box.size.height : 0;
    if (_cartBarHeight != height) {
      setState(() => _cartBarHeight = height);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    scrollController.removeListener(_onStoreScroll);
    scrollController.dispose();
    _backToTopTop.dispose();
    _showBackToTop.dispose();
    _categoryScrollIndex.dispose();
    final StoreController storeController = Get.find<StoreController>();
    if (storeController.store?.id == widget.store?.id) {
      storeController.clearStoreCategoryItems();
    }
    super.dispose();
  }

  Future<void> initDataCall() async {
    final CartController cartController = Get.find<CartController>();
    if (cartController.allCartsGroups == null && !cartController.isAllCartsLoading) {
      cartController.getAllCarts(notify: false);
    }
    Get.find<StoreController>().resetFilter(isUpdate: false);
    if (Get.find<StoreController>().isSearching) {
      Get.find<StoreController>().changeSearchStatus(isUpdate: false);
    }
    Get.find<StoreController>().hideAnimation();
    await Get.find<StoreController>().getStoreDetails(Store(id: widget.store!.id), widget.fromModule, slug: '', calculateDistance: false)
        .then((value) {Get.find<StoreController>().showButtonAnimation();});
    if (Get.find<SplashController>().proStaus && AuthHelper.isLoggedIn()) {
      Get.find<ProController>().getProActiveOffer(
        moduleType: Get.find<StoreController>().store?.moduleType ?? Get.find<SplashController>().module?.moduleType,
      );
    }
    if (Get.find<CategoryController>().categoryList == null) {
      Get.find<CategoryController>().getCategoryList(true);
    }
    Get.find<StoreController>().getStoreBannerList(
      widget.store!.id ?? Get.find<StoreController>().store!.id,
    );
    Get.find<StoreController>().getStoreBogoOffers(
      widget.store!.id ?? Get.find<StoreController>().store!.id,
    );
    final int? bundleStoreId = widget.store!.id ?? Get.find<StoreController>().store?.id;
    final String? bundleModuleType = widget.store!.moduleType ?? Get.find<StoreController>().store?.moduleType;
    if (bundleStoreId != null && ModuleHelper.isBundleEnabled(moduleType: bundleModuleType)) {
      Get.find<BundleController>().getStoreBundles(bundleStoreId, reload: true, notify: false);
    }
    Get.find<BogoOfferController>().getBogoHomeData();
    Get.find<StoreController>().getRestaurantRecommendedItemList(
      widget.store!.id ?? Get.find<StoreController>().store!.id,
      false,
    );
    if (!ResponsiveHelper.isDesktop(Get.context)) {
      _ensureCatalogLoaded();
    }
    if (AuthHelper.isLoggedIn()) {
      Get.find<OrderController>().getStoreLastOrders(widget.store!.id ?? Get.find<StoreController>().store!.id);
      if(Get.find<SplashController>().proStaus && Get.find<ProfileController>().proStatus){
        Get.find<ProController>().getProActiveOffer(moduleType: Get.find<SplashController>().module?.moduleType);
      }
    }

    scrollController.addListener(_onStoreScroll);
  }

  void _onStoreScroll() {
    if (!scrollController.hasClients) return;
    // Chip tracking uses cached section positions. Measuring layout on every
    // scroll event walked every category header and made the menu feel sticky.
    _applyCategoryFromOffsets();
    _queueSectionMeasure();

    final bool showBackToTop = scrollController.position.pixels > _backToTopThreshold;
    if (showBackToTop != _showBackToTop.value) {
      if (showBackToTop) _backToTopTop.value = _resolveBackToTopTop();
      _showBackToTop.value = showBackToTop;
    }
  }

  void _handleTabTap(int index) {
    _userClickedTab = true;
    _pendingTabIndex = index;
    _categoryScrollIndex.value = index;
    _scrollToTab(index);
  }

  Future<void> _scrollToTab(int index) async {
    if (!scrollController.hasClients) {
      _userClickedTab = false;
      return;
    }

    Future<void> settle(double offset) async {
      final ScrollPosition position = scrollController.position;
      final double target = offset.clamp(position.minScrollExtent, position.maxScrollExtent);
      if ((target - position.pixels).abs() < 2) return;
      await scrollController.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    }

    final double? known = _targetOffsetForTab(index);
    if (known != null && known <= scrollController.position.maxScrollExtent + 1) {
      await settle(known);
    } else {
      // The section is still unbuilt. Step the lazy list forward until its
      // header has a real offset, instead of crawling there one short row at a time.
      for (int attempt = 0; attempt < 16; attempt++) {
        if (!mounted || !scrollController.hasClients) return;
        _measureSections();
        final double? offset = _targetOffsetForTab(index);
        final double max = scrollController.position.maxScrollExtent;
        if (offset != null && offset <= max + 24) {
          await settle(offset);
          break;
        }
        final double before = max;
        scrollController.jumpTo(max);
        await WidgetsBinding.instance.endOfFrame;
        if (!scrollController.hasClients) return;
        if ((scrollController.position.maxScrollExtent - before).abs() < 1) {
          final int target = _tabToRowIndex[index] ?? 0;
          await scrollController.scrollToIndex(target, preferPosition: AutoScrollPosition.begin, duration: const Duration(milliseconds: 180));
          break;
        }
      }
    }

    if (!mounted) return;
    _measureSections();
    final double? corrected = _targetOffsetForTab(index);
    if (corrected != null && scrollController.hasClients && (corrected - scrollController.offset).abs() > 36) {
      await settle(corrected);
    }
    if (!mounted) return;
    _userClickedTab = false;
    _pendingTabIndex = null;
    _applyCategoryFromOffsets();
  }

  double? _targetOffsetForTab(int tabIndex) {
    final double? stored = _sectionOffsets[tabIndex];
    if (stored == null) return null;
    return stored - (_appBarBottom + _categoryBarHeight);
  }

  void _syncTabsChanged({required bool hasMostPopular, required bool hasBundles, required int categoryCount}) {
    final int signature = (hasMostPopular ? 1 : 0) + (hasBundles ? 2 : 0) + (categoryCount * 4);
    if (_visibleTabSignature == signature) return;
    _visibleTabSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateCategoryScrollIndex();
    });
  }

  void _updateCategoryScrollIndex() {
    _measureSections();
    _applyCategoryFromOffsets();
  }

  void _queueSectionMeasure() {
    if (_sectionMeasureQueued) return;
    _sectionMeasureQueued = true;
    Future<void>.delayed(const Duration(milliseconds: 140), () {
      _sectionMeasureQueued = false;
      if (!mounted || !scrollController.hasClients) return;
      _measureSections();
      if (!_userClickedTab) _applyCategoryFromOffsets();
      if (_showBackToTop.value) _backToTopTop.value = _resolveBackToTopTop();
    });
  }

  void _measureSections() {
    if (!scrollController.hasClients) return;
    final double pixels = scrollController.position.pixels;
    final StoreController storeController = Get.find<StoreController>();
    final List<StoreItemCategory> cats = storeController.storeCategoryItemsModel?.categories ?? [];
    final bool hasMostPopular = storeController.recommendedItemModel?.items?.isNotEmpty == true;
    final bool hasBundles = _hasBundlesFor(storeController.store?.id ?? widget.store?.id);

    void measure(int tabIndex, GlobalKey? key) {
      final RenderObject? box = key?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final double top = box.localToGlobal(Offset.zero).dy;
      if (!top.isFinite) return;
      // Held in scroll space, where it stays true after the section unmounts.
      _sectionOffsets[tabIndex] = pixels + top;
    }

    if (hasMostPopular) measure(0, _popularSectionKey);
    if (hasBundles) measure(1, _bundleSectionKey);
    for (int i = 0; i < cats.length; i++) {
      measure(i + 2, categoryKeys[i]);
    }

    final RenderObject? tabs = _categoryTabsKey.currentContext?.findRenderObject();
    if (tabs is RenderBox && tabs.attached && tabs.hasSize) {
      final double tabsTop = tabs.localToGlobal(Offset.zero).dy;
      if (tabsTop.isFinite) _categoryBarScrollSpace = pixels + tabsTop;
    }
  }

  void _applyCategoryFromOffsets() {
    if (_userClickedTab || !scrollController.hasClients || _sectionOffsets.isEmpty) return;

    final StoreController storeController = Get.find<StoreController>();
    final List<StoreItemCategory> cats = storeController.storeCategoryItemsModel?.categories ?? [];
    final bool hasMostPopular = storeController.recommendedItemModel?.items?.isNotEmpty == true;
    final bool hasBundles = _hasBundlesFor(storeController.store?.id ?? widget.store?.id);
    final int firstTab = hasMostPopular ? 0 : (hasBundles ? 1 : (cats.isNotEmpty ? 2 : 0));

    final double anchor = _appBarBottom + _categoryBarHeight;
    final double pixels = scrollController.position.pixels;
    final bool movingTowardStart = pixels < _lastScrollPixels - 0.5;
    _lastScrollPixels = pixels;

    final List<MapEntry<int, double>> realized = <MapEntry<int, double>>[
      for (final MapEntry<int, double> entry in _sectionOffsets.entries)
        MapEntry<int, double>(entry.key, entry.value - pixels),
    ];

    final bool atPageTop = pixels <= scrollController.position.minScrollExtent + 1;
    final bool? barPinned = _categoryBarScrollSpace == null
        ? null
        : pixels >= _categoryBarScrollSpace! - _appBarBottom - 1;
    final int? resolved = activeStoreMenuTab(
      firstTab: firstTab,
      aboveMenu: atPageTop || barPinned == false,
      anchor: anchor,
      sectionTops: realized,
    );
    if (resolved == null) return;

    int autoIndex = resolved;
    final ScrollDirection direction = scrollController.position.userScrollDirection;
    // A tapped chip stays highlighted until the scroll arrives. Scrolling back
    // up releases it, otherwise the bar keeps the later chip at the top.
    final bool releasePending = _pendingTabIndex != null && (movingTowardStart
        || direction == ScrollDirection.forward || atPageTop || autoIndex >= _pendingTabIndex!);
    if (releasePending) {
      _pendingTabIndex = null;
    }
    if (_pendingTabIndex != null && direction == ScrollDirection.idle && autoIndex < _pendingTabIndex!) {
      autoIndex = _pendingTabIndex!;
    }

    if (_categoryScrollIndex.value != autoIndex) {
      _categoryScrollIndex.value = autoIndex;
    }
  }

  /// True while the category chips are stuck under the app bar.
  /// Null when the bar is not laid out yet.
  bool? _categoryBarIsPinned() {
    if (_categoryBarScrollSpace != null && scrollController.hasClients) {
      return scrollController.position.pixels >= _categoryBarScrollSpace! - _appBarBottom - 1;
    }
    final RenderObject? renderObject = _categoryTabsKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached || !renderObject.hasSize) {
      return null;
    }
    final double tabsTop = renderObject.localToGlobal(Offset.zero).dy;
    if (!tabsTop.isFinite) return null;
    return tabsTop <= _appBarBottom + 1;
  }

  double _resolveBackToTopTop() {
    final double anchorBottom = _categoryBarIsPinned() == true
        ? _appBarBottom + _categoryBarHeight
        : _appBarBottom;
    return anchorBottom + _backToTopGap;
  }

  GlobalKey _getSectionKey(int index) {
    if (!categoryKeys.containsKey(index)) {
      categoryKeys[index] = GlobalKey();
    }
    return categoryKeys[index]!;
  }

  void _syncRows(StoreCategoryItemModel? model) {
    if (identical(_rowsSource, model)) return;
    _rowsSource = model;
    _sectionOffsets.clear();
    _tabToRowIndex..clear()..[0] = 0..[1] = 1;
    if (model == null) {
      _rows = const <_StoreRow>[];
      return;
    }

    final List<StoreItemCategory> cats = model.categories ?? [];
    final Map<String, List<StoreCardItem>> itemMap = model.categoryWiseItems ?? {};

    final List<_StoreRow> rows = [];
    int autoIndex = 2;
    int renderedItems = 0;
    for (int ci = 0; ci < cats.length; ci++) {
      final List<StoreCardItem> items = itemMap[cats[ci].id.toString()] ?? [];
      if (items.isEmpty) continue;
      _tabToRowIndex[ci + 2] = autoIndex;
      rows.add(_HeaderRow(catIndex: ci, name: cats[ci].name ?? '', autoIndex: autoIndex));
      autoIndex++;
      rows.add(_ItemsGridRow(items: items));
      renderedItems += items.length;
    }

    assert(() {
      final Set<String> reachable = cats.map((StoreItemCategory c) => c.id.toString()).toSet();
      final Iterable<String> orphaned = itemMap.keys.where((String k) => !reachable.contains(k));
      if (orphaned.isNotEmpty) {
        final int lost = orphaned.fold(0, (int sum, String k) => sum + (itemMap[k]?.length ?? 0));
        debugPrint('StoreScreen: $lost item(s) under category id(s) ${orphaned.join(', ')} have no matching '
            'entry in `categories` and will NOT render.');
      }
      if (model.totalSize != null && renderedItems < model.totalSize!) {
        debugPrint('StoreScreen: rendering $renderedItems of ${model.totalSize} items '
            '(server sent limit=${model.limit}, offset=${model.offset}) — response is truncated server-side.');
      }
      return true;
    }());

    _rows = rows;
  }

  Widget _buildMobileItemsSliver(Store store, StoreController storeController) {
    final StoreCategoryItemModel? model = storeController.storeCategoryItemsModel;
    _syncRows(model);

    if (model == null) {
      return const SliverToBoxAdapter(child: _StoreItemsLoadingList());
    }

    final List<_StoreRow> rows = _rows;
    final bool hasMostPopular = !storeController.isSearching &&
        (storeController.recommendedItemModel?.items?.isNotEmpty ?? false);
    final bool hasBundles = !storeController.isSearching && _hasBundlesFor(store.id);
    _syncTabsChanged(
      hasMostPopular: hasMostPopular, hasBundles: hasBundles,
      categoryCount: storeController.storeCategoryItemsModel?.categories?.length ?? 0,
    );
    if (rows.isEmpty && !hasMostPopular && !hasBundles) {
      return MultiSliver(children: [
        SliverFillRemaining(hasScrollBody: false,
          child: Container(height: 300, alignment: Alignment.center, child: Text('no_item_available'.tr)),
        ),
      ]);
    }

    return MultiSliver(children: [
      SliverToBoxAdapter(
        child: AutoScrollTag(
          key: const ValueKey('sec_0'),
          controller: scrollController,
          index: 0,
          child: KeyedSubtree(
            key: _popularSectionKey,
            child: _MostPopularItemsSection(store: store, storeController: storeController),
          ),
        ),
      ),
      if (hasBundles)
        SliverToBoxAdapter(
          child: AutoScrollTag(
            key: const ValueKey('sec_1'),
            controller: scrollController,
            index: 1,
            child: KeyedSubtree(key: _bundleSectionKey, child: BundleItemsTabSection(storeId: store.id!)),
          ),
        ),
      SliverLayoutBuilder(
        builder: (BuildContext context, SliverConstraints constraints) {
          final double width = constraints.crossAxisExtent;
          final int columns = _menuColumnCount(width);
          final Color sheet = Theme.of(context).cardColor;
          final List<Widget> slivers = <Widget>[];
          for (final _StoreRow row in rows) {
            if (row is _HeaderRow) {
              slivers.add(SliverToBoxAdapter(
                child: AutoScrollTag(
                  key: ValueKey<String>('cat_${row.catIndex}'),
                  controller: scrollController,
                  index: row.autoIndex,
                  child: Container(
                    key: _getSectionKey(row.catIndex),
                    width: double.infinity,
                    color: sheet,
                    padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 20, Dimensions.paddingSizeDefault, 12),
                    child: Text(
                      row.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, letterSpacing: -0.2),
                    ),
                  ),
                ),
              ));
            } else if (row is _ItemsGridRow) {
              final int itemCount = row.items.length;
              final int rowCount = (itemCount / columns).ceil();
              slivers.add(DecoratedSliver(
                decoration: BoxDecoration(color: sheet),
                sliver: SliverPadding(
                  padding: const EdgeInsets.fromLTRB(_menuGridHorizontal, 0, _menuGridHorizontal, 8),
                  sliver: SliverList.builder(
                    itemCount: rowCount,
                    itemBuilder: (BuildContext context, int rowIndex) {
                      return Padding(
                        padding: EdgeInsets.only(bottom: rowIndex == rowCount - 1 ? 0 : _menuMainSpacing),
                        child: _MenuFoodRow(
                          columns: columns,
                          start: rowIndex * columns,
                          itemCount: itemCount,
                          slotWidth: (width - _menuGridHorizontal * 2 - _menuCrossSpacing * (columns - 1)) / columns,
                          buildItem: (int index, double slotWidth) => RepaintBoundary(
                            child: FoodItemCard(
                              data: _storeMenuItem(row.items[index], store),
                              width: slotWidth,
                              index: index,
                              inStore: true,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ));
            }
          }
          slivers.add(SliverToBoxAdapter(child: ColoredBox(color: sheet, child: SizedBox(height: _cartBarHeight + 12))));
          return MultiSliver(children: slivers);
        },
      ),
    ]);
  }

  void _scrollToTop() {
    if (!scrollController.hasClients) return;
    scrollController.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
  }

  void _openCartBottomSheet(int? storeId) {
    if (storeId == null || !mounted) return;
    CartScreen.openAsBottomSheet(context, storeId: storeId);
  }

  void _handleBack() {
    if (widget.fromDeeplink) {
      Get.find<SplashController>().setDeeplink(null);
      Get.offAllNamed(RouteHelper.getInitialRoute());
    } else {
      Get.back();
    }
  }

  void _openStoreSearch(Store store) {
    Get.toNamed(RouteHelper.getSearchStoreItemRoute(store.id));
  }

  Widget _buildStoreSliverHeader(BuildContext context, Store store, StoreController storeController) {
    final double topPadding = MediaQuery.of(context).padding.top;
    final double maxH = _storeExpandedHeight(context);
    final double minH = 52 + topPadding;

    return SliverAppBar(
      pinned: true,
      expandedHeight: maxH,
      collapsedHeight: 52,
      toolbarHeight: 52,
      backgroundColor: Theme.of(context).cardColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      actions: const [SizedBox()],
      flexibleSpace: LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) {
        final double t = ((maxH - constraints.maxHeight) / (maxH - minH)).clamp(0.0, 1.0);
        final double coverOpacity = (1 - t * 1.6).clamp(0.0, 1.0);
        final double verifiedOpacity = (1 - t * 2).clamp(0.0, 1.0);
        return Stack(fit: StackFit.expand, children: <Widget>[
          Container(color: Theme.of(context).cardColor),

          // Cover stays opaque and a card-coloured overlay fades in on top (same
          // look as fading the cover over the card background): an Opacity whose
          // value changes every scroll frame forces a full-width offscreen layer.
          Offstage(
            offstage: coverOpacity == 0,
            child: IgnorePointer(
              ignoring: t > 0.5,
              child: Stack(children: <Widget>[
                Positioned.fill(
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      minHeight: _storeCoverFullHeight(context),
                      maxHeight: _storeCoverFullHeight(context),
                      child: _StoreCoverBackdrop(store: store, storeController: storeController, interactive: true),
                    ),
                  ),
                ),

                PositionedDirectional(
                  top: topPadding + 12, start: Dimensions.paddingSizeDefault,
                  child: _StoreCircleIconButton(icon: Icons.arrow_back, onTap: _handleBack),
                ),

                PositionedDirectional(
                  top: topPadding + 12, end: Dimensions.paddingSizeDefault,
                  child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                    _StoreCircleIconButton(icon: CupertinoIcons.search, onTap: () => _openStoreSearch(store)),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                    if (AppConstants.webHostedUrl.isNotEmpty) ...[
                      _StoreCircleIconButton(icon: Icons.share_outlined, onTap: storeController.shareStore),
                      const SizedBox(width: Dimensions.paddingSizeSmall),
                    ],
                    _StoreFavouriteCircleButton(store: store),
                  ]),
                ),

                if (store.verifiedSeller == 1 && verifiedOpacity > 0)
                  Positioned(
                    left: Dimensions.paddingSizeDefault, bottom: Dimensions.paddingSizeDefault,
                    child: Opacity(opacity: verifiedOpacity, child: const _VerifiedChip()),
                  ),
              ]),
            ),
          ),

          if (coverOpacity < 1)
            IgnorePointer(child: ColoredBox(color: Theme.of(context).cardColor.withValues(alpha: 1 - coverOpacity))),
        ]);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    _appBarBottom = 70 + MediaQuery.of(context).padding.top;
    _pinnedTopInset = _appBarBottom + _categoryBarHeight;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (widget.fromDeeplink) {
          Get.find<SplashController>().setDeeplink(null);
          Get.offAllNamed(RouteHelper.getInitialRoute());
        } else {
          try {
            Get.back();
          } catch (e) {
            return;
          }
        }
      },
      child: Scaffold(
        appBar: ResponsiveHelper.isDesktop(context) ? const WebMenuBar() : null,
        endDrawer: const MenuDrawer(),
        endDrawerEnableOpenDragGesture: false,
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: Stack(children: [
          GetBuilder<StoreController>(
            builder: (storeController) {
            return GetBuilder<CategoryController>(
              builder: (categoryController) {
                Store? store;
                final bool storeReady = storeController.store != null && storeController.store!.name != null;
                if (storeReady) {
                  store = storeController.store;
                  storeController.setCategoryList();
                  if (!_initialCategorySet) {
                    _initialCategorySet = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _updateCategoryScrollIndex();
                    });
                  }
                }

                return storeReady
                  ? GetBuilder<BundleController>(builder: (bundleController) {
                    final Widget scrollView = CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(), controller: scrollController,
                      // Build a few rows ahead so a fling and a category jump don't lay the menu out one screen at a time.
                      scrollCacheExtent: const ScrollCacheExtent.pixels(1200), slivers: [
                    ResponsiveHelper.isDesktop(context)
                      ? SliverToBoxAdapter(
                        child: Container(
                          color: const Color(0xFF171A29),
                          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                          alignment: Alignment.center,
                          child: Center(
                            child: SizedBox(
                              width: Dimensions.webMaxWidth,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                                  child: Row(children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                                        child: Stack(children: [
                                          CustomImage(fit: BoxFit.fill, height: 240, width: 590,
                                            image: store?.coverPhotoFullUrl ?? '',
                                            cacheWidth: ImageCacheHelper.pixels(context, 590),
                                            cacheHeight: ImageCacheHelper.pixels(context, 240),
                                          ),
                                          store?.discount != null
                                            ? Positioned(bottom: 0, left: 0, right: 0,
                                              child: Container(
                                                width: double.infinity,
                                                decoration: BoxDecoration(color: Theme.of(context).primaryColor),
                                                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                                                child: Text(
                                                  _storeDiscountBannerText(store!.discount!),
                                                  style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),
                                                  textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ) : const SizedBox(),
                                        ]),
                                      ),
                                    ),
                                    const SizedBox(width: Dimensions.paddingSizeLarge),
                                    Expanded(child: StoreDescriptionViewWidget(store: store)),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                        )
                      : _buildStoreSliverHeader(context, store!, storeController),

                     
                      (ResponsiveHelper.isDesktop(context) && (storeController.bogoOfferList?.isNotEmpty ?? false))
                        ? SliverToBoxAdapter(child: BogoStoreSectionWidget(
                            offers: storeController.bogoOfferList!, storeId: store?.id,
                          ))
                        : const SliverToBoxAdapter(child: SizedBox()),

                      (ResponsiveHelper.isDesktop(context) && store?.id != null)
                        ? SliverToBoxAdapter(child: BundleStoreSectionWidget(storeId: store!.id!))
                        : const SliverToBoxAdapter(child: SizedBox()),

                      (ResponsiveHelper.isDesktop(context) && storeController.recommendedItemModel != null && storeController.recommendedItemModel!.items!.isNotEmpty)
                        ? SliverToBoxAdapter(child: Container(
                          color: Theme.of(context).primaryColor.withValues(alpha: 0.10),
                          child: Center(
                            child: SizedBox(
                              width: Dimensions.webMaxWidth,
                              height: ResponsiveHelper.isDesktop(context) ? 325 : 125,
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const SizedBox(height: Dimensions.paddingSizeSmall),
                                Text(
                                  'recommended_for_you'.tr,
                                  style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                                Text(
                                  'here_is_what_you_might_like'.tr,
                                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
                                ),
                                const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                                SizedBox(
                                  height: 250,
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    scrollDirection: Axis.horizontal,
                                    itemCount: storeController.recommendedItemModel!.items!.length,
                                    padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
                                    itemBuilder: (context, index) {
                                      return Container(
                                        width: 225,
                                        padding: const EdgeInsets.only(right: Dimensions.paddingSizeSmall, left: Dimensions.paddingSizeExtraSmall),
                                        margin: const EdgeInsets.only(right: Dimensions.paddingSizeSmall),
                                        child: WebItemWidget(isStore: false,
                                          item: storeController.recommendedItemModel!.items![index],
                                          store: null, index: index, length: null, isCampaign: false, inStore: true,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        )) : const SliverToBoxAdapter(child: SizedBox()),

                      ///web view..
                      ResponsiveHelper.isDesktop(context)
                        ? SliverToBoxAdapter(child: FooterView(child: SizedBox(
                          width: Dimensions.webMaxWidth,
                          child: Column(children: [
                            store?.announcementActive ?? false ? Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                                border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.2)),
                              ),
                              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                              margin: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                              child: Row(children: [
                                Image.asset(Images.announcement, height: 20, width: 20),
                                const SizedBox(width: Dimensions.paddingSizeSmall),

                                Flexible(
                                  child: Text(store?.announcementMessage ?? '',
                                    style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                                  ),
                                ),
                              ]),
                            ) : const SizedBox(),
                            const SizedBox(height: Dimensions.paddingSizeDefault),
                            Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.start, children: [
                              SizedBox(
                                width: 175,
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Expanded(
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      scrollDirection: Axis.vertical,
                                      itemCount: (storeController.categoryList?.length ?? 0) > 1 ? storeController.categoryList!.length : 0,
                                      padding: const EdgeInsets.only(left: Dimensions.paddingSizeSmall),
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemBuilder: (context, index) {
                                        return InkWell(
                                          onTap: () {
                                            storeController.setCategoryIndex(index, itemSearching: storeController.isSearching);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.bottomRight, end: Alignment.topLeft,
                                                  colors: <Color>[
                                                    index == storeController.categoryIndex ? Theme.of(context).primaryColor.withValues(alpha: 0.50) : Colors.transparent,
                                                    index == storeController.categoryIndex ? Theme.of(context).cardColor : Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                                Text(
                                                  storeController.categoryList![index].name!,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: index == storeController.categoryIndex
                                                      ? robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor)
                                                      : robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                                                ),
                                              ]),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),

                                  Container(
                                    height: (storeController.categoryList?.length ?? 0) * 50, width: 1,
                                    color: Theme.of(context).disabledColor.withValues(alpha: 0.5),
                                  ),
                                ]),
                              ),
                              const SizedBox(width: Dimensions.paddingSizeLarge),

                              Expanded(
                                child: Column(children: [
                                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                                    Container(
                                      padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                                      height: 45, width: 430,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                                        color: Theme.of(context).cardColor,
                                        border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.40)),
                                      ),
                                      child: Row(children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _searchController,
                                            textInputAction: TextInputAction.search,
                                            decoration: InputDecoration(
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                                              hintText: 'search_for_items'.tr,
                                              hintStyle: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(Dimensions.radiusSmall), borderSide: BorderSide.none),
                                              filled: true,
                                              fillColor: Theme.of(context).cardColor,
                                              isDense: true,
                                              prefixIcon: Icon(Icons.search, color: Theme.of(context).primaryColor.withValues(alpha: 0.50)),
                                            ),
                                            onSubmitted: (String? value) {
                                              if (value!.isNotEmpty) {
                                                Get.find<StoreController>().getStoreSearchItemList(_searchController.text.trim(), widget.store!.id.toString(), 1, storeController.type,);
                                              }
                                            },
                                            onChanged: (String? value) {},
                                          ),
                                        ),
                                        const SizedBox(width: Dimensions.paddingSizeSmall),

                                        !storeController.isSearching ? CustomButton(
                                          radius: Dimensions.radiusSmall,
                                          height: 40, width: 74,
                                          buttonText: 'search'.tr,
                                          isBold: false,
                                          fontSize: Dimensions.fontSizeSmall,
                                          onPressed: () {
                                            storeController.getStoreSearchItemList(
                                              _searchController.text.trim(),
                                              widget.store!.id.toString(), 1,
                                              storeController.type,
                                            );
                                          },
                                        )
                                        : InkWell(
                                          onTap: () {_searchController.text = '';storeController.initSearchData();storeController.changeSearchStatus();},
                                          child: Container(
                                            decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                                            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: Dimensions.paddingSizeSmall),
                                            child: const Icon(Icons.clear, color: Colors.white),
                                          ),
                                        ),
                                      ]),
                                    ),
                                    const SizedBox(width: Dimensions.paddingSizeDefault),

                                    InkWell(
                                      onTap: () {
                                        Get.dialog(const FilterWidget());
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                                          color: Theme.of(context).cardColor,
                                          border: Border.all(color: Theme.of(context,).primaryColor, width: 1),
                                        ),
                                        padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                                        child: Icon(Icons.filter_list, size: 24, color: Theme.of(context).primaryColor),
                                      ),
                                    ),

                                    /*(Get.find<SplashController>().configModel!.moduleConfig!.module!.vegNonVeg! && Get.find<SplashController>().configModel!.toggleVegNonVeg!)
                                    ? SizedBox(
                                      width: 300,
                                      height:  30,
                                      child:  ListView.builder(
                                        shrinkWrap: true,
                                        scrollDirection: Axis.horizontal,
                                        itemCount: Get.find<ItemController>().itemTypeList.length,
                                        padding: const EdgeInsets.only(left: Dimensions.paddingSizeSmall),
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemBuilder: (context, index) {
                                          return Padding(
                                            padding: const EdgeInsets.only(right: Dimensions.paddingSizeSmall),
                                            child:  CustomCheckBoxWidget(
                                              title: Get.find<ItemController>().itemTypeList[index].tr,
                                              value: storeController.type == Get.find<ItemController>().itemTypeList[index],
                                              onClick: () {
                                                if(storeController.isSearching){
                                                  storeController.getStoreSearchItemList(
                                                    storeController.searchText, widget.store!.id.toString(), 1, Get.find<ItemController>().itemTypeList[index],
                                                  );
                                                } else {
                                                  storeController.getStoreItemList(storeController.store!.id, 1, Get.find<ItemController>().itemTypeList[index], true);
                                                }
                                              },
                                            ),
                                          );
                                        },
                                      ),
                                    ) : const SizedBox(),*/
                                                  ]),
                                  const SizedBox(height: Dimensions.paddingSizeSmall),

                                  PaginatedListView(
                                    scrollController: scrollController,
                                    onPaginate: (int? offset) async {
                                      if (storeController.isSearching) {
                                        await storeController.getStoreSearchItemList(
                                          storeController.searchText, widget.store!.id.toString(), offset!, storeController.type,
                                        );
                                      } else {
                                        await storeController.getStoreItemList(widget.store!.id ?? storeController.store!.id,
                                          offset!, storeController.type, false,
                                        );
                                      }
                                    },
                                    totalSize: storeController.isSearching ? storeController.storeSearchItemModel?.totalSize : storeController.storeItemModel?.totalSize,
                                    offset: storeController.isSearching ? storeController.storeSearchItemModel?.offset : storeController.storeItemModel?.offset,
                                    itemView: WebItemsView(isStore: false, stores: null, fromStore: true,
                                      items: storeController.isSearching ? storeController.storeSearchItemModel?.items
                                          : ((storeController.categoryList?.isNotEmpty ?? false) && storeController.storeItemModel != null) ? storeController.storeItemModel!.items : null,
                                      inStorePage: true,
                                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
                                    ),
                                  ),
                                ]),
                              ),
                            ]),
                          ]),
                        ))) : const SliverToBoxAdapter(child: SizedBox()),

                      ///mobile view..
                      ResponsiveHelper.isDesktop(context) ? const SliverToBoxAdapter(child: SizedBox()) : SliverToBoxAdapter(child: _MobileStoreOverview(store: store!)),

                      GetBuilder<BogoOfferController>(builder: (bogoOfferController) {
                        final List<StoreBogoOfferModel> storeOffers = storeController.bogoOfferList ?? const <StoreBogoOfferModel>[];
                        // showHomeCard only reports that the module has a live offer. Whether
                        // this store runs one is a separate question, and the sheet behind the
                        // card opened empty on every store that does not.
                        if(!bogoOfferController.showHomeCard || storeOffers.isEmpty) {
                          return const SliverToBoxAdapter(child: SizedBox.shrink());
                        }
                        return SliverToBoxAdapter(
                          child: Container(
                            color: Theme.of(context).cardColor,
                            padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                            child: BogoOfferCardWidget(
                              bordered: true,
                              onTap: () => StoreBogoOfferListSheet.show(context, offers: storeOffers),
                            ),
                          ),
                        );
                      }),

                      !Get.find<SplashController>().proStaus || Get.find<ProfileController>().proStatus ? const SliverToBoxAdapter(child: SizedBox()) : SliverToBoxAdapter(
                        child: Container(
                          color: Theme.of(context).cardColor,
                          padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall),
                          child: ProPlanBannerWidget(
                            onSubscribe: () {
                              final Store? storeData = Get.find<StoreController>().store;
                              Get.find<ProController>().saveCurrentPath(route: RouteHelper.getStoreRoute(
                                id: storeData?.id, page: 'store', slug: storeData?.slug ?? '',
                              ));
                              SubscriptionPlanScreen.open();
                            },
                          ),
                        ),
                      ),

                      if((Get.find<OrderController>().storeLastOrders?.isNotEmpty ?? false)) const SliverToBoxAdapter(child: Column( children: [
                        Padding(
                          padding: EdgeInsets.only( bottom: Dimensions.paddingSizeSmall, top: Dimensions.paddingSizeExtraSmall),
                          child: LastOrdersSectionWidget(fromStore: true),
                        ),
                      ])),

                      ResponsiveHelper.isDesktop(context) ? const SliverToBoxAdapter(child: SizedBox())
                        : ((storeController.categoryList?.isNotEmpty ?? false) || _hasBundlesFor(store?.id))
                        ? SliverPersistentHeader(pinned: true,
                            delegate: SliverDelegate(height: _categoryBarHeight,
                              child: _StoreCategoryTabs(key: _categoryTabsKey, storeController: storeController,
                                activeIndexNotifier: _categoryScrollIndex, onTabTap: _handleTabTap,
                                hasBundles: _hasBundlesFor(store?.id),
                              ),
                            ),
                          ) : const SliverToBoxAdapter(child: SizedBox()),

                      ResponsiveHelper.isDesktop(context) ? const SliverToBoxAdapter(child: SizedBox())
                          : _buildMobileItemsSliver(store!, storeController),
                    ],
                    );
                    if (ResponsiveHelper.isDesktop(context)) return scrollView;
                    return Stack(fit: StackFit.expand, children: [
                      Positioned(
                        top: 0, left: 0, right: 0,
                        height: _storeCoverFullHeight(context),
                        child: IgnorePointer(
                          child: _StoreCoverBackdrop(store: store!, storeController: storeController, interactive: false),
                        ),
                      ),
                      scrollView,
                      Positioned(
                        top: 0, left: 0, right: 0,
                        child: _StoreCollapsedBar(
                          scrollController: scrollController,
                          store: store,
                          onBack: _handleBack,
                          onSearch: () => _openStoreSearch(store!),
                        ),
                      ),
                    ]);
                  }) : const StoreScreenShimmerWidget();
              },
            );
          },
        ),

          ValueListenableBuilder<double?>(
            valueListenable: _backToTopTop,
            builder: (context, top, _) => ValueListenableBuilder<bool>(
              valueListenable: _showBackToTop,
              builder: (context, visible, _) => BackToTopButton(visible: visible, onTap: _scrollToTop,
                top: top ?? (_appBarBottom + _backToTopGap),
              ),
            ),
          ),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              key: _cartBarKey,
              // Built from the store controller, not a lookup inside it: the gate below
              // needs the store, and without a builder the bar stayed hidden until some
              // other setState — a scroll — happened to rebuild the screen.
              child: GetBuilder<StoreController>(
              builder: (storeController) {
              return GetBuilder<CartController>(
              builder: (cartController) {
                WidgetsBinding.instance.addPostFrameCallback((_) => _syncCartBarHeight());
                if (ResponsiveHelper.isDesktop(context)) return const SizedBox();
                final Store? currentStore = storeController.store;
                final int? currentStoreId = widget.store?.id ?? currentStore?.id;
                if (currentStoreId == null || currentStore == null) return const SizedBox();
                final AllCartsModel? existingCart = cartController.getCartsForStore(currentStoreId);
                final bool? isHappyHourRunning = currentStore.isHappyHourRunning;
                return GetBuilder<HappyHourController>(builder: (happyHourController) {
            
                  final bool bannerVisible = happyHourController.showStoreBanner(isHappyHourRunning);
                final bool hasStoreCart = cartController.storeHasItems(currentStoreId);
                if (!hasStoreCart && !bannerVisible) return const SizedBox();

              
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    HappyHourMilestoneBannerWidget(
                      subtotal: existingCart != null
                        ? cartController.calculateGCartSubTotal(cartController.localCartsOfGroup(existingCart)) : 0,
                      isHappyHourRunning: isHappyHourRunning, storeId: currentStoreId,
                      bottomInset: !hasStoreCart ? MediaQuery.of(context).padding.bottom : 0,
                      tappable: false,
                    ),
                    if (hasStoreCart) bannerVisible
                      ? Container(color: Theme.of(context).cardColor, child: BottomAddToCartWidget(storeId: currentStoreId))
                      : BottomAddToCartWidget(storeId: currentStoreId),
                  ]);
                });
              },
              );
              },
              ),
            ),
          ),
        ]),

        floatingActionButton: GetBuilder<StoreController>(
          builder: (storeController) {
            return Visibility(
              visible: storeController.showFavButton &&
                Get.find<SplashController>().configModel!.moduleConfig!.module!.orderAttachment! &&
                (storeController.store?.prescriptionOrder ?? false) &&
                Get.find<SplashController>().configModel!.prescriptionStatus!,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                  boxShadow: [BoxShadow(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.5),
                    blurRadius: 10, offset: const Offset(2, 2),
                  )],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 800),
                    width: storeController.currentState == true ? 0 : ResponsiveHelper.isDesktop(context) ? 180 : 150,
                    height: 30,
                    curve: Curves.linear,
                    child: Center(
                      child: Text(
                        'prescription_order'.tr,
                        textAlign: TextAlign.center,
                        style: robotoMedium.copyWith(color: Theme.of(context).primaryColor),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),

                  InkWell(
                    onTap: () {
                      if (AuthHelper.isLoggedIn()) {
                        Get.find<CheckoutController>().updateFirstTime();
                        Get.find<CheckoutController>().updateFirstTimeCodActive();
                        Get.toNamed(
                          RouteHelper.getCheckoutRoute('prescription', storeId: storeController.store!.id),
                          arguments: CheckoutScreen(fromCart: false, cartList: null, storeId: storeController.store!.id),
                        );
                      } else {
                        showCustomSnackBar("you_are_not_logged_in".tr);
                      }
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                      ),
                      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                      child: Image.asset(Images.prescriptionIcon, height: 25, width: 25),
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Cover painted at [_storeCoverFullHeight] and aligned to the top, so the
/// piece inside the app bar and the piece behind the info card are one photo.
class _StoreCoverBackdrop extends StatelessWidget {
  final Store store;
  final StoreController storeController;
  final bool interactive;

  const _StoreCoverBackdrop({required this.store, required this.storeController, required this.interactive});

  @override
  Widget build(BuildContext context) {
    final double height = _storeCoverFullHeight(context);
    final banners = storeController.storeBanners;
    if (interactive && banners != null && banners.isNotEmpty) {
      return StoreHeaderBanner(banners: banners, height: height);
    }
    final String url = (banners != null && banners.isNotEmpty)
        ? (banners.first.imageFullUrl ?? store.coverPhotoFullUrl ?? '')
        : (store.coverPhotoFullUrl ?? '');
    if (banners != null && banners.isNotEmpty) {
      return CustomImage(image: url, width: double.infinity, height: height, fit: BoxFit.fill);
    }
    return _StoreCoverImage(url: url, height: height);
  }
}

class _StoreCollapsedBar extends StatelessWidget {
  final ScrollController scrollController;
  final Store store;
  final VoidCallback onBack;
  final VoidCallback onSearch;

  const _StoreCollapsedBar({
    required this.scrollController,
    required this.store,
    required this.onBack,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scrollController,
      builder: (BuildContext context, Widget? child) {
        final double pixels = scrollController.hasClients ? scrollController.position.pixels : 0;
        final double t = _storeHeaderCollapseT(context, pixels);
        final double barOpacity = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
        final double titleT = ((t - 0.8) / 0.2).clamp(0.0, 1.0);
        final double topPadding = MediaQuery.of(context).padding.top;
        return IgnorePointer(
          ignoring: t < 0.5,
          child: Opacity(
            opacity: barOpacity,
            child: ColoredBox(
              color: Theme.of(context).cardColor,
              child: Padding(
                padding: EdgeInsets.only(top: topPadding, left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault),
                child: Container(
                  height: 52,
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                  child: Row(children: [
                    _StoreSoftIconButton(icon: Icons.arrow_back, onTap: onBack),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                    Expanded(
                      child: ClipRect(
                        child: Transform.translate(
                          offset: Offset(0, (1 - titleT) * 14),
                          child: Opacity(
                            opacity: titleT,
                            child: Text(
                              store.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                    _StoreSoftIconButton(icon: CupertinoIcons.search, onTap: onSearch),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MobileStoreOverview extends StatelessWidget {
  final Store store;

  const _MobileStoreOverview({required this.store});

  @override
  Widget build(BuildContext context) {
    final Color card = Theme.of(context).cardColor;
    return Stack(children: [
      Positioned(
        top: _storeCardOverlap, left: 0, right: 0, bottom: 0,
        child: ColoredBox(color: card),
      ),
      Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Center(
      child: Container(
        width: Dimensions.webMaxWidth,
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
          boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: Dimensions.paddingSizeDefault, left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3), width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(children: [
                    CustomImage(image: store.logoFullUrl ?? '', height: 44, width: 44, fit: BoxFit.cover,
                      cacheWidth: ImageCacheHelper.pixels(context, 44),
                    ),
                    Get.find<StoreController>().isStoreOpen(store) ? const SizedBox()
                      : const Positioned(left: 0, right: 0, bottom: 0, child: ClosedRibbonBadge()),
                  ]),
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(store.name ?? '', maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge),
                  ),
                  _StoreAddressRow(store: store),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            child: _StoreStatsCard(store: store),
          ),
          _StoreAnnouncementScroller(store: store),
        ]),
      ),
      ),
      ),
    ]);
  }
}

class _StoreAddressRow extends StatelessWidget {
  final Store store;

  const _StoreAddressRow({required this.store});

  @override
  Widget build(BuildContext context) {
    final String address = store.address ?? '';
    if (address.isEmpty) {
      return const SizedBox.shrink();
    }
    final bool hasCoordinates = double.tryParse(store.latitude ?? '') != null
        && double.tryParse(store.longitude ?? '') != null;

    final Widget row = Row(children: [
      Icon(Icons.location_on_outlined, color: Theme.of(context).colorScheme.tertiary, size: 14),
      Flexible(
        child: Text(address, maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.tertiary,
            decoration: hasCoordinates ? TextDecoration.underline : null, decorationColor: Theme.of(context).colorScheme.tertiary),
        ),
      ),
    ]);

    if (!hasCoordinates) {
      return row;
    }
    return InkWell(
      onTap: () => Get.toNamed(RouteHelper.getMapRoute(
        AddressModel(id: store.id, address: store.address, latitude: store.latitude,
          longitude: store.longitude, contactPersonNumber: '', contactPersonName: '', addressType: '',
        ), 'store', Get.find<SplashController>().getModuleConfig(Get.find<SplashController>().module!.moduleType!).newVariation!,
        storeName: store.name, slug: store.slug ?? store.name!,
      )),
      child: row,
    );
  }
}

String _storeDiscountBannerText(Discount discount) {
  final StringBuffer text = StringBuffer(
    discount.discountType == 'percent'
        ? '${discount.discount ?? 0}%'
        : PriceConverter.convertPrice(discount.discount ?? 0),
  );
  if ((discount.minPurchase ?? 0) > 0) {
    text.write(' ${'discount_will_be_applicable_when_order_amount_exceeds_is_more_than'.tr}'
        ' ${PriceConverter.convertPrice(discount.minPurchase)},');
  }
  if ((discount.maxDiscount ?? 0) > 0) {
    text.write(' ${'Max'.tr}: ${PriceConverter.convertPrice(discount.maxDiscount)}');
  }
  text.write(' ${'discount_is_applicable'.tr}');
  return text.toString();
}
String _storeDiscountConditions(Discount discount) {
  final List<String> parts = <String>[];
  if ((discount.minPurchase ?? 0) > 0) {
    parts.add('${'min_purchase'.tr} ${PriceConverter.convertPrice(discount.minPurchase)}');
  }
  if ((discount.maxDiscount ?? 0) > 0) {
    parts.add('${'and_max_discount_is'.tr} ${PriceConverter.convertPrice(discount.maxDiscount)}');
  }
  return parts.isEmpty ? 'valid_for_all_items'.tr : parts.join(' ');
}

class _StoreStatsCard extends StatelessWidget {
  final Store store;

  const _StoreStatsCard({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: context.appColors.border),
      ),
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
      child: Row(children: [
        Expanded(
          child: InkWell(
            onTap: () => Get.toNamed(RouteHelper.getStoreReviewRoute(store.id, store.name, store, slug: store.slug ?? store.name!)),
            child: _StoreStatItem(isRatingPill: true,
              value: (store.avgRating ?? 0).toStringAsFixed(1), label: '${store.ratingCount ?? 0}${(store.ratingCount != null && store.ratingCount! > 5) ? '+ ${'reviews'.tr}' : ' ${ 'review'.tr}'}',
            ),
          ),
        ),
        const _StoreStatDivider(),
        Expanded(child: _StoreStatItem(value: store.deliveryTime ?? '', label: 'delivery_time'.tr)),
        
        if ((store.minimumOrder ?? 0) > 0) ...[
          const _StoreStatDivider(),
          Expanded(child: _StoreStatItem(value: PriceConverter.convertPrice(store.minimumOrder), label: 'min_order'.tr)),
        ],
      ]),
    );
  }
}

class _StoreStatItem extends StatelessWidget {
  /// Draws [value] inside the green rating pill used on store cards.
  final bool isRatingPill;
  final String value;
  final String label;

  const _StoreStatItem({this.isRatingPill = false, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      isRatingPill
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: context.appColors.rating, borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded, size: 14, color: Colors.white),
                const SizedBox(width: 2),
                Text(value, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: Colors.white)),
              ]),
            )
          : Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
            ),
      const SizedBox(height: 2),
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
      ),
    ]);
  }
}

class _StoreStatDivider extends StatelessWidget {
  const _StoreStatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 42, color: context.appColors.border);
  }
}

class _StoreAnnouncementScroller extends StatelessWidget {
  final Store store;

  const _StoreAnnouncementScroller({required this.store});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProController>(builder: (proController) {
      final Widget? proCard = _buildProCard(proController);
      final List<_StoreOfferData> offers = _buildOffers(context);
      if (proCard == null && offers.isEmpty) {
        return const SizedBox(height: Dimensions.paddingSizeSmall);
      }
      final List<Widget> cards = <Widget>[
        ?proCard,
        ...offers.map((_StoreOfferData offer) => _StoreOfferCard(data: offer)),
      ];

      return Padding(
        padding: const EdgeInsets.only(top: Dimensions.paddingSizeLarge, bottom: Dimensions.paddingSizeSmall),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(cards.length, (int index) {
                return Padding(
                  padding: EdgeInsets.only(right: index < cards.length - 1 ? Dimensions.paddingSizeDefault : 0),
                  child: cards[index],
                );
              }),
            ),
          ),
        ),
      );
    });
  }

  Widget? _buildProCard(ProController proController) {
    if (!Get.find<SplashController>().proStaus || !Get.find<ProfileController>().proStatus) {
      return null;
    }
    final ProActiveBenefit? benefit = proController.activeOfferModel?.benefit;
    if (benefit == null || !proController.isBenefitAllowedForCurrentModule(benefit.type)) {
      return null;
    }

    final bool hasMin = benefit.minOrderStatus == true && (benefit.minOrderAmount ?? 0) > 0;
    final String savingSubtitle = hasMin
        ? '${'min_purchase'.tr} ${PriceConverter.convertPrice(benefit.minOrderAmount)} ${'and_special_saving_for_mart_pro_members'.tr}'
        : 'special_saving_for_mart_pro_members'.tr;

    String? headline;
    String subtitle = savingSubtitle;

    switch (benefit.type!) {
      case ProBenefitType.discount:
        final double pct = benefit.percentage ?? 0;
        if (pct > 0) headline = '${pct.toStringAsFixed(pct % 1 == 0 ? 0 : 1)}% OFF';
        break;

      case ProBenefitType.deliveryFee:
        if (benefit.offerType == ProOfferType.fullFree) {
          headline = 'free_delivery'.tr;
        } else if ((benefit.chargeDiscountPercentage ?? 0) > 0) {
          headline = '${(benefit.chargeDiscountPercentage ?? 0).toStringAsFixed(0)}% OFF';
        }
        break;

      case ProBenefitType.coupon:
        headline = 'pro_coupon'.tr;
        subtitle = 'you_have_a_coupon_as_a_pro_member'.tr;
        break;
    }

    if (headline == null) return null;
    return _StoreProCard(discountText: headline, subtitle: subtitle);
  }

  List<_StoreOfferData> _buildOffers(BuildContext context) {
    final List<_StoreOfferData> offers = [];
    if (store.discount != null && (store.discount!.discount ?? 0) > 0) {
      offers.add(
        _StoreOfferData(
          title: _discountTitle(store),
          message: _storeDiscountConditions(store.discount!),
          imageUrl: Images.discountOfferIcon,
          color: Color.alphaBlend(Theme.of(context).colorScheme.secondary.withAlpha(30), Theme.of(context).cardColor),
          tint: Theme.of(context).primaryColor,
        ),
      );
    }

    // Add active coupons
    if (store.activeCoupons != null && store.activeCoupons!.isNotEmpty) {
      for (var couponJson in store.activeCoupons!) {
        final CouponModel coupon = CouponModel.fromJson(couponJson);
        offers.add(
          _StoreOfferData(
            title: '${coupon.discount}% OFF',
            subTitle: '(${coupon.title})',
            message: '${'min_order'.tr} ${coupon.minPurchase} ${'valid_for_all_items'.tr}',
            imageUrl: Images.couponRedIcon,
            color: Color.alphaBlend(context.appColors.offer.withAlpha(30), Theme.of(context).cardColor),
            tint: context.appColors.offer,
            isCoupon: true,
            coupon: coupon,
          ),
        );
      }
    }
    if (store.announcementActive == true && (store.announcementMessage ?? '').isNotEmpty) {
      offers.add(
        _StoreOfferData(title: 'announcement'.tr, message: store.announcementMessage ?? '',
          imageUrl: Images.announcement,
          color: Color.alphaBlend(Theme.of(context).primaryColor.withAlpha(30), Theme.of(context).cardColor),
        ),
      );
    }
    return offers;
  }

  String _discountTitle(Store store) {
    final double discount = store.discount?.discount ?? 0;
    if (store.discount?.discountType == 'percent') {return '${discount.toStringAsFixed(discount % 1 == 0 ? 0 : 1)}% OFF';}
    return '${PriceConverter.convertPrice(discount)} OFF';
  }
}

class _AnnouncementPalette {
  const _AnnouncementPalette._();

  static bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color card(BuildContext context, Color light, {Color? tint}) => _isDark(context)
      ? Color.alphaBlend((tint ?? light).withValues(alpha: 0.20), Theme.of(context).cardColor) : light;

  static Color title(BuildContext context) => _isDark(context)
      ? (Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white) : const Color(0xFF1F2A44);

  static Color body(BuildContext context) => _isDark(context)
      ? Theme.of(context).hintColor : const Color(0xFF777777);
}

class _StoreOfferData {
  final String title;
  final String? subTitle;
  final String message;
  final String imageUrl;
  final Color color;
  final Color? tint;
  final bool isCoupon;
  final CouponModel? coupon;

  const _StoreOfferData({
    required this.title,
    required this.message,
    required this.imageUrl,
    required this.color,
    this.tint,
    this.isCoupon = false,
    this.subTitle,
    this.coupon,
  });
}

class _StoreOfferCard extends StatelessWidget {
  final _StoreOfferData data;

  const _StoreOfferCard({required this.data});

  @override
  Widget build(BuildContext context) {
    // Discounts and coupons carry a tint; an announcement doesn't, and keeps its own icon.
    final bool isDeal = data.tint != null;
    final Color accent = data.tint ?? Theme.of(context).primaryColor;
    final cardContent = Container(
      width: 200,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall,),
      // A soft wash of the accent rather than a border, so the coupon's notches
      // (cut by CouponClipper) don't leave gaps in an outline.
      decoration: BoxDecoration(
        color: Color.alphaBlend(accent.withValues(alpha: 0.08), Theme.of(context).cardColor),
        borderRadius: data.isCoupon ? null : BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 28, height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: isDeal ? accent : accent.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: isDeal
              ? Text('%', style: robotoBlack.copyWith(fontSize: Dimensions.fontSizeDefault, color: Colors.white))
              : Image.asset(data.imageUrl, height: 14, width: 14),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge?.color),
            ),
            if (data.subTitle != null)
              Text(data.subTitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: accent),
              ),
            const SizedBox(height: 2),
            Text(
              data.message,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
            ),
          ]),
        ),
      ]),
    );

    final Widget card = data.isCoupon
      ? ClipPath(
          clipper: CouponClipper(borderRadius: 16, notchRadius: 12),
          child: cardContent,
        )
      : cardContent;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showStoreOfferSheet(context, _OfferDetailSheet(
        title: data.title,
        subTitle: data.subTitle,
        message: data.message,
        accentColor: data.color,
        imageAsset: data.imageUrl,
        coupon: data.coupon,
      )),
      child: card,
    );
  }
}

class _StoreProCard extends StatelessWidget {
  final String discountText;
  final String subtitle;

  const _StoreProCard({required this.discountText, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    const Color proBlue = Color(0xFF3B5BDB);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showStoreOfferSheet(context, _OfferDetailSheet(
        title: discountText,
        message: subtitle,
        accentColor: const Color(0xFFE9F0FF),
        isPro: true,
      )),
      child: Container(
      width: 200,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(color: _AnnouncementPalette.card(context, const Color(0xFFE9F0FF)), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 3),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_rounded, size: 16, color: proBlue),
              const SizedBox(width: 3),
              Text('pro'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: proBlue)),
            ]),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Flexible(
            child: Text(discountText, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: _AnnouncementPalette.title(context)),
            ),
          ),
        ]),
        const SizedBox(height: Dimensions.paddingSizeSmall),
        Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: _AnnouncementPalette.body(context)),
        ),
      ]),
      ),
    );
  }
}

void _showStoreOfferSheet(BuildContext context, Widget sheet) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => sheet,
  );
}

class _OfferDetailSheet extends StatelessWidget {
  final String title;
  final String? subTitle;
  final String message;
  final Color accentColor;
  final String? imageAsset;
  final CouponModel? coupon;
  final bool isPro;

  const _OfferDetailSheet({
    required this.title, required this.message, required this.accentColor,
    this.subTitle, this.imageAsset, this.coupon, this.isPro = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color hint = Theme.of(context).hintColor;
    final Color textColor = Theme.of(context).textTheme.bodyLarge!.color!;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge)),
      ),
      child: SafeArea(
        top: false,
        child: Stack(children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [

              Center(child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                decoration: BoxDecoration(color: Theme.of(context).disabledColor.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(10)),
              )),

              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  height: 48, width: 48, alignment: Alignment.center,
                  decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
                  child: isPro
                      ? const Icon(Icons.star_rounded, color: Color(0xFF3B5BDB), size: 26)
                      : (imageAsset != null
                          ? Image.asset(imageAsset!, height: 24, width: 24)
                          : Icon(Icons.local_offer_outlined, color: Theme.of(context).primaryColor, size: 24)),
                ),
                const SizedBox(width: Dimensions.paddingSizeDefault),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: textColor)),
                  if (subTitle != null && subTitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subTitle!, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: hint)),
                  ],
                ])),
                const SizedBox(width: 30),
              ]),

              const SizedBox(height: Dimensions.paddingSizeDefault),
              Text(message, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: hint, height: 1.4)),

              if (coupon != null) ...[
                const SizedBox(height: Dimensions.paddingSizeLarge),
                Text('coupon_code'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: hint)),
                const SizedBox(height: Dimensions.paddingSizeSmall),
                _CouponCodeBox(code: coupon!.code ?? '', accent: Theme.of(context).primaryColor),
                const SizedBox(height: Dimensions.paddingSizeDefault),
                if ((coupon!.minPurchase ?? 0) > 0) _detailRow(context, 'min_order'.tr, PriceConverter.convertPrice(coupon!.minPurchase)),
                if ((coupon!.maxDiscount ?? 0) > 0) _detailRow(context, 'max_discount'.tr, PriceConverter.convertPrice(coupon!.maxDiscount)),
                if ((coupon!.expireDate ?? '').isNotEmpty) _detailRow(context, 'valid_till'.tr, coupon!.expireDate!.split(' ').first),
              ],
            ]),
          ),
        ),

        Positioned(
          top: Dimensions.paddingSizeDefault,
          right: Dimensions.paddingSizeDefault,
          child: InkWell(
            onTap: () => Get.back(),
            borderRadius: BorderRadius.circular(50),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
              decoration: BoxDecoration(color: Theme.of(context).disabledColor.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(Icons.close, size: 18, color: hint),
            ),
          ),
        ),
      ]),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Text(label, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
        const Spacer(),
        Text(value, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge!.color)),
      ]),
    );
  }
}

class _CouponCodeBox extends StatelessWidget {
  final String code;
  final Color accent;

  const _CouponCodeBox({required this.code, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        Expanded(
          child: Text(code, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, letterSpacing: 1.5, color: Theme.of(context).textTheme.bodyLarge!.color),
          ),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        InkWell(
          onTap: () {
            if (code.isEmpty) return;
            Clipboard.setData(ClipboardData(text: code));
            showCustomSnackBar('coupon_code_copied'.tr, isError: false);
          },
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.copy_rounded, size: 16, color: accent),
              const SizedBox(width: 4),
              Text('copy'.tr.toUpperCase(), style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: accent)),
            ]),
          ),
        ),
      ]),
    );
  }
}

const double _categoryBarHeight = 56;

class _StoreCategoryTabs extends StatefulWidget {
  final StoreController storeController;
  final ValueNotifier<int> activeIndexNotifier;
  final void Function(int index) onTabTap;
  final bool hasBundles;

  const _StoreCategoryTabs({super.key,
    required this.storeController, required this.activeIndexNotifier, required this.onTabTap, required this.hasBundles,
  });

  @override
  State<_StoreCategoryTabs> createState() => _StoreCategoryTabsState();
}

class _StoreCategoryTabsState extends State<_StoreCategoryTabs> {
  final ScrollController _tabScrollController = ScrollController();
  final Map<int, GlobalKey> _tabKeys = {};
  final GlobalKey _containerKey = GlobalKey();
  List<int> _visibleTabs = const <int>[];

  GlobalKey _getTabKey(int index) => _tabKeys.putIfAbsent(index, () => GlobalKey());

  @override
  void initState() {
    super.initState();
    widget.activeIndexNotifier.addListener(_onActiveIndexChanged);
  }

  @override
  void didUpdateWidget(_StoreCategoryTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndexNotifier != widget.activeIndexNotifier) {
      oldWidget.activeIndexNotifier.removeListener(_onActiveIndexChanged);
      widget.activeIndexNotifier.addListener(_onActiveIndexChanged);
    }
  }

  @override
  void dispose() {
    widget.activeIndexNotifier.removeListener(_onActiveIndexChanged);
    _tabScrollController.dispose();
    super.dispose();
  }

  void _onActiveIndexChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToActiveTab(widget.activeIndexNotifier.value);
    });
  }

  void _scrollToActiveTab(int index, {bool revealed = false}) {
    if (!_tabScrollController.hasClients) return;

    // The first chip lives at offset 0 in both directions. Centering it in RTL
    // scrolls the row away from the start, and the chip is often not built
    // once the row has moved on, so a context lookup cannot bring it back.
    if (_visibleTabs.isNotEmpty && index == _visibleTabs.first) {
      if (_tabScrollController.offset < 1) return;
      _tabScrollController.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }

    final BuildContext? tabContext = _tabKeys[index]?.currentContext;
    if (tabContext == null) {
      if (revealed) return;
      final int position = _visibleTabs.indexOf(index);
      final int count = _visibleTabs.length;
      if (position < 0 || count <= 1) return;
      final double maxExtent = _tabScrollController.position.maxScrollExtent;
      final double guess = maxExtent * position / (count - 1);
      _tabScrollController.jumpTo(guess.clamp(0.0, maxExtent));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.activeIndexNotifier.value != index) return;
        _scrollToActiveTab(index, revealed: true);
      });
      return;
    }

    final RenderBox? tabBox = tabContext.findRenderObject() as RenderBox?;
    final RenderBox? containerBox = _containerKey.currentContext?.findRenderObject() as RenderBox?;
    if (tabBox == null || containerBox == null || !tabBox.attached || !containerBox.attached) return;

    final double tabCenter = (tabBox.localToGlobal(Offset.zero).dx - containerBox.localToGlobal(Offset.zero).dx) + tabBox.size.width / 2;
    final double viewportWidth = _tabScrollController.position.viewportDimension;
    final AxisDirection axis = _tabScrollController.position.axisDirection;
    // LTR grows right: a positive offset moves the chip left. RTL grows left.
    final double delta = axis == AxisDirection.left ? viewportWidth / 2 - tabCenter : tabCenter - viewportWidth / 2;
    final double targetOffset = (_tabScrollController.offset + delta).clamp(0.0, _tabScrollController.position.maxScrollExtent);
    if ((targetOffset - _tabScrollController.offset).abs() < 8) return;

    _tabScrollController.animateTo(targetOffset, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final StoreController storeController = widget.storeController;
    final bool hasMostPopular = storeController.recommendedItemModel?.items?.isNotEmpty == true;
    final List<StoreItemCategory> cats = storeController.storeCategoryItemsModel?.categories ?? [];

    final List<int> visibleTabs = <int>[
      if (hasMostPopular) 0,
      if (widget.hasBundles) 1,
      for (int ci = 0; ci < cats.length; ci++) ci + 2,
    ];
    _visibleTabs = visibleTabs;
    final int tabCount = visibleTabs.length;

    final Color ink = Theme.of(context).textTheme.bodyLarge!.color!;
    final Color accent = Theme.of(context).colorScheme.primary;
    final Color card = Theme.of(context).cardColor;
    final Color selectedFill = Color.alphaBlend(accent.withValues(alpha: 0.12), card);

    return ValueListenableBuilder<int>(
      valueListenable: widget.activeIndexNotifier,
      builder: (context, activeIndex, _) => Center(
        child: Container(
          key: _containerKey,
          width: Dimensions.webMaxWidth,
          height: _categoryBarHeight,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
            boxShadow: [BoxShadow(color: Theme.of(context).shadowColor, blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: tabCount == 0 ? const SizedBox() : ListView.separated(
            controller: _tabScrollController,
            scrollDirection: Axis.horizontal,
            itemCount: tabCount,
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: 8),
            separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final int index = visibleTabs[i];
              final bool selected = index == activeIndex;
              final String label = index == 0 ? 'most_popular'.tr : index == 1 ? 'bundle_offer'.tr : (cats[index - 2].name ?? '');
              return Semantics(
                button: true,
                selected: selected,
                child: InkWell(
                  key: _getTabKey(index),
                  onTap: () => widget.onTabTap(index),
                  borderRadius: BorderRadius.circular(100),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 40,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: selected ? selectedFill : card,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: selected ? accent : Theme.of(context).dividerColor,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: robotoBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                          color: selected ? accent : ink,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
class _MostPopularItemsSection extends StatelessWidget {
  final Store store;
  final StoreController storeController;

  const _MostPopularItemsSection({required this.store, required this.storeController});

  @override
  Widget build(BuildContext context) {
    final List<Item>? items = storeController.recommendedItemModel?.items;
    if (storeController.isSearching || items == null || items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(width: double.infinity, color: Theme.of(context).cardColor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 26),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            child: Text('most_popular'.tr,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, letterSpacing: -0.2),
            ),
          ),
          const SizedBox(height: 14),
          GetBuilder<FavouriteController>(
            builder: (favouriteController) {
              return SizedBox(
                height: 310,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  itemCount: items.length,
                  separatorBuilder: (BuildContext context, int index) => Gaps.horizontalGapOf(Dimensions.paddingSizeSmall),
                  itemBuilder: (BuildContext context, int index) => RepaintBoundary(
                    child: FoodItemCard(data: items[index], width: 158, index: index, inStore: true),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

sealed class _StoreRow {
  const _StoreRow();
}

const double _menuGridHorizontal = 15;
const double _menuCrossSpacing = 10;
const double _menuMainSpacing = 12;

int _menuColumnCount(double width) {
  if (width >= 1000) return 4;
  if (width >= 680) return 3;
  return 2;
}

/// One product row. Height follows the taller card, so a short name does not
/// leave a reserved hole above the next row.
class _MenuFoodRow extends StatelessWidget {
  final int columns;
  final int start;
  final int itemCount;
  final double? slotWidth;
  final Widget Function(int index, double width) buildItem;

  const _MenuFoodRow({
    required this.columns,
    required this.start,
    required this.itemCount,
    required this.buildItem,
    this.slotWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int column = 0; column < columns; column++) ...<Widget>[
          if (column > 0) const SizedBox(width: _menuCrossSpacing),
          Expanded(
            child: start + column < itemCount
                ? (slotWidth != null
                    ? buildItem(start + column, slotWidth!)
                    : LayoutBuilder(
                        builder: (BuildContext context, BoxConstraints constraints) {
                          return buildItem(start + column, constraints.maxWidth);
                        },
                      ))
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

Item _storeMenuItem(StoreCardItem data, Store store) {
  final Item item = data.toItem();
  item.avgRating ??= 0;
  item.storeName ??= store.name;
  item.storeLogoFullUrl ??= store.logoFullUrl;
  item.verifiedSeller ??= store.verifiedSeller;
  if (store.delivery == true && store.freeDelivery == true) {
    item.freeDelivery = true;
  }
  return item;
}

class _HeaderRow extends _StoreRow {
  final int catIndex;
  final String name;
  final int autoIndex;
  const _HeaderRow({required this.catIndex, required this.name, required this.autoIndex});
}

class _ItemsGridRow extends _StoreRow {
  final List<StoreCardItem> items;
  const _ItemsGridRow({required this.items});
}

class _StoreItemsLoadingList extends StatelessWidget {
  const _StoreItemsLoadingList();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = _menuColumnCount(constraints.maxWidth);
        return ColoredBox(
          color: Theme.of(context).cardColor,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_menuGridHorizontal, 16, _menuGridHorizontal, 8),
            child: Column(
              children: [
                for (int rowIndex = 0; rowIndex < 2; rowIndex++)
                  Padding(
                    padding: EdgeInsets.only(bottom: rowIndex == 1 ? 0 : _menuMainSpacing),
                    child: _MenuFoodRow(
                      columns: columns,
                      start: rowIndex * columns,
                      itemCount: columns * 2,
                      buildItem: (_, _) => const _MenuFoodSkeleton(),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MenuFoodSkeleton extends StatelessWidget {
  const _MenuFoodSkeleton();

  @override
  Widget build(BuildContext context) {
    final Color bone = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE9E9E9);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      AspectRatio(
        aspectRatio: 1,
        child: Container(decoration: BoxDecoration(color: bone, borderRadius: BorderRadius.circular(Dimensions.radiusLarge))),
      ),
      const SizedBox(height: Dimensions.paddingSizeDefault),
      Container(height: 12, width: double.infinity, margin: const EdgeInsetsDirectional.only(end: 28), decoration: BoxDecoration(color: bone, borderRadius: BorderRadius.circular(99))),
      const SizedBox(height: 8),
      Container(height: 12, width: double.infinity, margin: const EdgeInsetsDirectional.only(end: 48), decoration: BoxDecoration(color: bone, borderRadius: BorderRadius.circular(99))),
      const SizedBox(height: 8),
      Container(height: 14, width: 64, decoration: BoxDecoration(color: bone, borderRadius: BorderRadius.circular(99))),
    ]);
  }
}

class _StoreCoverImage extends StatelessWidget {
  final String? url;

  final double height;

  const _StoreCoverImage({required this.url, required this.height});

  @override
  Widget build(BuildContext context) {
    final String source = url?.trim() ?? '';

    if (source.isEmpty) {
      return _placeholder();
    }

    // CustomImage = disk cache + decode at display size (Image.network re-downloaded
    // on every visit and decoded at full resolution). The decode width is pinned
    // to the screen: [height] changes every frame while the header collapses and
    // must not change the cache key.
    return CustomImage(
      image: source,
      width: double.infinity,
      height: height,
      cacheWidth: ImageCacheHelper.widthPixels(context, double.infinity),
    );
  }

  Widget _placeholder() => Image.asset(Images.placeholder, fit: BoxFit.cover);
}

class _StoreCircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StoreCircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color:  Theme.of(context).cardColor, shape: const CircleBorder(), elevation: 2,
      shadowColor: const Color(0x22000000),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: InkWell(
          customBorder: const CircleBorder(), onTap: onTap,
          child: Icon(icon, size: 24),
        ),
      ),
    );
  }
}

class _StoreSoftIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StoreSoftIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(50),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(50),
          onTap: onTap,
          child: Icon(icon, size: 24),
        ),
      ),
    );
  }
}

class _StoreFavouriteCircleButton extends StatelessWidget {
  final Store store;

  const _StoreFavouriteCircleButton({required this.store});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<FavouriteController>(
      builder: (favouriteController) {
        final bool isWished = favouriteController.wishStoreIdList.contains(store.id);
        return _StoreCircleIconButton(
          icon: isWished ? Icons.favorite : Icons.favorite_border,
          onTap: () {
            HapticFeedback.lightImpact();
            if (AuthHelper.isLoggedIn()) {
              isWished ? favouriteController.removeFromFavouriteList(store.id, true) : favouriteController.addToFavouriteList(null, store.id, true);
            } else {
              showCustomSnackBar('you_are_not_logged_in'.tr);
            }
          },
        );
      },
    );
  }
}

class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF4285F4), borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.verified, color: Colors.white, size: 16),
        const SizedBox(width: 4),
        Text(
          'Verified',
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),
        ),
      ]),
    );
  }
}

class SliverDelegate extends SliverPersistentHeaderDelegate {
  Widget child;
  double height;

  SliverDelegate({required this.child, this.height = 100});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(SliverDelegate oldDelegate) {
    return oldDelegate.maxExtent != height || oldDelegate.minExtent != height || child != oldDelegate.child;
  }
}
