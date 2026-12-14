import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/enums/data_source_enum.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/common/widgets/item_new_bottom_sheet.dart';
import 'package:sixam_mart/features/cart/controllers/cart_controller.dart';
import 'package:sixam_mart/features/cart/screens/global_cart_screen.dart';
import 'package:sixam_mart/features/item/screens/item_details_new_screen.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/features/cart/domain/models/cart_model.dart';
import 'package:sixam_mart/features/checkout/domain/models/place_order_body_model.dart';
import 'package:sixam_mart/features/item/domain/models/basic_medicine_model.dart';
import 'package:sixam_mart/features/item/domain/models/common_condition_model.dart';
import 'package:sixam_mart/features/item/domain/models/item_model.dart';
import 'package:sixam_mart/features/item/domain/models/item_review_model.dart';
import 'package:sixam_mart/features/item/domain/services/item_service_interface.dart';
import 'package:sixam_mart/helper/date_converter.dart';
import 'package:sixam_mart/helper/module_helper.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/util/app_constants.dart';

class ItemController extends GetxController implements GetxService {
  final ItemServiceInterface itemServiceInterface;
  ItemController({required this.itemServiceInterface});

  List<Item>? _popularItemList;
  List<Item>? get popularItemList => _popularItemList;

  List<Item>? _reviewedItemList;
  List<Item>? get reviewedItemList => _reviewedItemList;

  List<Item>? _recommendedItemList;
  List<Item>? get recommendedItemList => _recommendedItemList;

  List<Item>? _discountedItemList;
  List<Item>? get discountedItemList => _discountedItemList;

  List<Categories>? _reviewedCategoriesList;
  List<Categories>? get reviewedCategoriesList => _reviewedCategoriesList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final Set<int> _directAddsInFlight = <int>{};
  bool get isDirectlyAdding => _directAddsInFlight.isNotEmpty;

  // Popular / reviewed / discounted each paginate independently. They used to share
  // one _pageSize and one _offsetList, which was harmless only because the dashboard
  // fetched all three back-to-back. They are now fetched at different times (each
  // section fetches when it scrolls into view), so a shared cursor would let
  // whichever loaded last overwrite the others' total and break their "load more".
  int? _popularPageSize = 0;
  int? _reviewedPageSize = 0;
  int? _discountedPageSize = 0;

  /// Total item count for one of the three lists. Selected the same way as
  /// [hasMoreData] — [isPopular], else [isSpecial] (discounted), else reviewed.
  int? pageSizeFor({bool isPopular = false, bool isSpecial = false}) {
    if (isPopular) {
      return _popularPageSize;
    } else if (isSpecial) {
      return _discountedPageSize;
    } else {
      return _reviewedPageSize;
    }
  }

  final List<String> _popularOffsetList = [];
  final List<String> _reviewedOffsetList = [];
  final List<String> _discountedOffsetList = [];

  int _offset = 1;
  int get offset => _offset;

  List<int>? _variationIndex;
  List<int>? get variationIndex => _variationIndex;

  List<List<bool?>> _selectedVariations = [];
  List<List<bool?>> get selectedVariations => _selectedVariations;

  int? _quantity = 1;
  int? get quantity => _quantity;

  List<bool> _addOnActiveList = [];
  List<bool> get addOnActiveList => _addOnActiveList;

  List<int?> _addOnQtyList = [];
  List<int?> get addOnQtyList => _addOnQtyList;

  final String _popularType = 'all';
  String get popularType => _popularType;

  final String _reviewedType = 'all';
  String get reviewType => _reviewedType;

  final String _discountedType = 'all';
  String get discountedType => _discountedType;

  static final List<String> _itemTypeList = ['all', 'veg', 'non_veg'];
  List<String> get itemTypeList => _itemTypeList;

  int _imageIndex = 0;
  int get imageIndex => _imageIndex;

  int _cartIndex = -1;
  int get cartIndex => _cartIndex;

  Item? _item;
  Item? get item => _item;

  ItemReviewModel? _itemReviewModel;
  ItemReviewModel? get itemReviewModel => _itemReviewModel;

  bool _isItemReviewLoading = false;
  bool get isItemReviewLoading => _isItemReviewLoading;

  int _productSelect = 0;
  int get productSelect => _productSelect;

  int _imageSliderIndex = 0;
  int get imageSliderIndex => _imageSliderIndex;

  List<bool> _collapseVariation = [];
  List<bool> get collapseVariation => _collapseVariation;

  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  bool _isReadMore = false;
  bool get isReadMore => _isReadMore;

  BasicMedicineModel? _basicMedicineModel;
  BasicMedicineModel? get basicMedicineModel => _basicMedicineModel;

  List<CommonConditionModel>? _commonConditions;
  List<CommonConditionModel>? get commonConditions => _commonConditions;

  bool _isCommonConditionsLoading = false;

  int _selectedCommonCondition = 0;
  int get selectedCommonCondition => _selectedCommonCondition;

  List<Item>? _conditionWiseProduct;
  List<Item>? get conditionWiseProduct => _conditionWiseProduct;

  ItemModel? _featuredCategoriesItem;
  ItemModel? get featuredCategoriesItem => _featuredCategoriesItem;

  int _selectedCategory = 0;
  int get selectedCategory => _selectedCategory;

  static final List<String> _sortOptions = [
    'default',
    'a_to_z',
    'z_to_a',
    'high',
    'low',
  ];
  List<String> get sortOptions => _sortOptions;

  String _selectedSortOption = 'default';
  String get selectedSortOption => _selectedSortOption;

  final List<String> _filter = [];
  List<String>? get filter => _filter;

  int? _rating;
  int? get rating => _rating;

  final List<int> _selectedCategoryIds = [];
  List<int> get selectedCategoryIds => _selectedCategoryIds;

  double _selectedMinPrice = 0;
  double get selectedMinPrice => _selectedMinPrice;

  double _selectedMaxPrice = 9999999999;
  double get selectedMaxPrice => _selectedMaxPrice;

  List<Categories>? _categoryList = [];
  List<Categories>? get categoryList => _categoryList;

  bool _isAvailableItems = false;
  bool get isAvailableItems => _isAvailableItems;

  bool _isUnAvailableItems = false;
  bool get isUnAvailableItems => _isUnAvailableItems;

  bool _isTopRated = false;
  bool get isTopRated => _isTopRated;

  bool _isMostLoved = false;
  bool get isMostLoved => _isMostLoved;

  bool _isPopular = false;
  bool get isPopular => _isPopular;

  bool _isLatest = false;
  bool get isLatest => _isLatest;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  final TextEditingController _searchController = TextEditingController(
    text: '',
  );
  TextEditingController get searchController => _searchController;

  void clearSearch({bool withUpdate = true}) {
    _searchController.text = '';
    _isSearching = false;
    if (withUpdate) {
      update();
    }
  }

  void toggleCategory(int? categoryId) {
    if (_selectedCategoryIds.contains(categoryId)) {
      _selectedCategoryIds.remove(categoryId);
    } else {
      _selectedCategoryIds.add(categoryId!);
    }
    update();
  }

  void setMinAndMaxPrice(double min, double max, {bool withUpdate = true}) {
    _selectedMinPrice = min;
    _selectedMaxPrice = max;
    if (withUpdate) {
      update();
    }
  }

  void toggleAvailableItems() {
    _isAvailableItems = !_isAvailableItems;
    if (_isAvailableItems) {
      _filter.add("available_now");
    } else {
      _filter.remove("available_now");
    }
    update();
  }

  void toggleUnavailableItems() {
    _isUnAvailableItems = !_isUnAvailableItems;
    if (_isUnAvailableItems) {
      _filter.add("un_available_now");
    } else {
      _filter.remove("un_available_now");
    }
    update();
  }

  void toggleTopRated() {
    _isTopRated = !_isTopRated;
    if (_isTopRated) {
      _filter.add("top_rated");
    } else {
      _filter.remove("top_rated");
    }
    update();
  }

  void toggleMostLoved() {
    _isMostLoved = !_isMostLoved;
    if (_isMostLoved) {
      _filter.add("most_loved");
    } else {
      _filter.remove("most_loved");
    }
    update();
  }

  void togglePopular() {
    _isPopular = !_isPopular;
    if (_isPopular) {
      _filter.add("popular");
    } else {
      _filter.remove("popular");
    }
    update();
  }

  void toggleLatest() {
    _isLatest = !_isLatest;
    if (_isLatest) {
      _filter.add("latest");
    } else {
      _filter.remove("latest");
    }
    update();
  }

  void setSelectedRating(int rating) {
    _rating = rating;
    update();
  }

  void setSelectedSortOption(String option) {
    _selectedSortOption = option;

    for (var element in _sortOptions) {
      if (_filter.contains(element)) {
        _filter.remove(element);
      } else if (element == _selectedSortOption) {
        _filter.add(element);
      }
    }
    update();
  }

  void selectCategory(int index) {
    _selectedCategory = index;
    update();
  }

  void applyFilters({bool isPopular = false, bool isSpecial = false}) {
    if (isPopular) {
      getPopularItemList(
        notify: true,
        offset: '1',
        dataSource: DataSourceEnum.client,
      );
    } else if (isSpecial) {
      getDiscountedItemList(
        notify: true,
        offset: '1',
        dataSource: DataSourceEnum.client,
      );
    } else {
      getReviewedItemList(
        notify: true,
        offset: '1',
        dataSource: DataSourceEnum.client,
      );
    }
  }

  void resetFilters({bool isPopular = false, bool isSpecial = false}) {
    _selectedCategoryIds.clear();
    _filter.clear();
    _rating = null;
    _selectedMinPrice = 0;
    _selectedMaxPrice = 9999999999;
    _isAvailableItems = false;
    _isUnAvailableItems = false;
    _isTopRated = false;
    _isMostLoved = false;
    _isPopular = false;
    _isLatest = false;
    _selectedSortOption = 'default';
    _searchController.text = '';

    if (isPopular) {
      getPopularItemList(offset: '1', dataSource: DataSourceEnum.client);
    } else if (isSpecial) {
      getDiscountedItemList(offset: '1', dataSource: DataSourceEnum.client);
    } else {
      getReviewedItemList(offset: '1', dataSource: DataSourceEnum.client);
    }

    update();
  }

  void clearFilters({bool isPopular = false, bool isSpecial = false}) {
    _selectedCategoryIds.clear();
    _filter.clear();
    _rating = null;
    _selectedMinPrice = 0;
    _selectedMaxPrice = 9999999999;
    _isAvailableItems = false;
    _isUnAvailableItems = false;
    _isTopRated = false;
    _isMostLoved = false;
    _isPopular = false;
    _isLatest = false;
    _selectedSortOption = 'default';
    _searchController.text = '';

    if (isPopular) {
      getPopularItemList(
        offset: '1',
        dataSource: DataSourceEnum.client,
        firstTimeCategoryLoad: true,
      );
    } else if (isSpecial) {
      getDiscountedItemList(
        offset: '1',
        dataSource: DataSourceEnum.client,
        firstTimeCategoryLoad: true,
      );
    } else {
      getReviewedItemList(
        offset: '1',
        dataSource: DataSourceEnum.client,
        firstTimeCategoryLoad: true,
      );
    }
  }

  void selectCommonCondition(int index) {
    _selectedCommonCondition = index;
    _conditionWiseProduct = null;
    update();
    getConditionsWiseItem(_commonConditions![index].id!, false);
  }

  void changeReadMore({bool? value, bool notify = true}) {
    _isReadMore = value ?? !_isReadMore;
    if (notify) {
      update();
    }
  }

  void setCurrentIndex(int index, bool notify) {
    _currentIndex = index;
    if (notify) {
      update();
    }
  }

  void clearItemLists() {
    _popularItemList = null;
    _reviewedItemList = null;
    _discountedItemList = null;
    _featuredCategoriesItem = null;
    _recommendedItemList = null;
    _commonConditions = null;
    _conditionWiseProduct = null;
    _selectedCommonCondition = 0;
  }

  void showBottomLoader() {
    _isLoading = true;
    update();
  }

  void setOffset(int offset) {
    _offset = offset;
  }

  bool hasMoreData({bool isPopular = false, bool isSpecial = false}) {
    if (isPopular) {
      return _popularItemList != null &&
          _popularItemList!.length < _popularPageSize!;
    } else if (isSpecial) {
      return _discountedItemList != null &&
          _discountedItemList!.length < _discountedPageSize!;
    } else {
      return _reviewedItemList != null &&
          _reviewedItemList!.length < _reviewedPageSize!;
    }
  }

  Future<void> getPopularItemList({
    required String offset,
    DataSourceEnum dataSource = DataSourceEnum.local,
    bool notify = false,
    bool firstTimeCategoryLoad = false,
  }) async {
    if (_searchController.text.isEmpty) {
      _isSearching = false;
      if (notify) update();
    } else {
      _isSearching = true;
      if (notify) update();
    }

    if (offset == '1') {
      _popularOffsetList.clear();
      _offset = 1;
      _popularItemList = null;
      if (firstTimeCategoryLoad) _categoryList = null;
      if (notify) update();
    }

    if (!_popularOffsetList.contains(offset)) {
      _popularOffsetList.add(offset);

      ItemModel? itemModel = await itemServiceInterface.getPopularItemList(
        type: _popularType,
        source: dataSource,
        offset: _offset,
        search: _searchController.text,
        categoryIds: _selectedCategoryIds,
        filter: _filter,
        rating: _rating,
        minPrice: _selectedMinPrice,
        maxPrice: _selectedMaxPrice,
      );

      _preparePopularItems(itemModel, offset, firstTimeCategoryLoad);

      if (dataSource == DataSourceEnum.local) {
        getPopularItemList(
          notify: notify,
          dataSource: DataSourceEnum.client,
          offset: '1',
        );
      }
    } else {
      if (isLoading) {
        _isLoading = false;
        update();
      }
    }
  }

  void _preparePopularItems(
    ItemModel? itemModel,
    String offset,
    bool firstTimeCategoryLoad,
  ) {
    if (itemModel != null) {
      if (offset == '1') {
        _popularItemList = [];
        if (firstTimeCategoryLoad) _categoryList = [];
      }
      // `items`/`categories` are absent on some endpoints — /items/discounted
      // and /items/popular return only `data` + `pagination`, with no
      // `categories` at all. Force-unwrapping threw here, and because the
      // throw landed before `update()` the section never rebuilt: the list
      // was populated but the UI sat on its shimmer forever.
      _popularItemList!.addAll(itemModel.items ?? <Item>[]);
      if (firstTimeCategoryLoad) _categoryList!.addAll(itemModel.categories ?? <Categories>[]);
      _popularPageSize = itemModel.totalSize;
      _isLoading = false;
    }
    update();
  }

  Future<void> getReviewedItemList({
    required String offset,
    DataSourceEnum dataSource = DataSourceEnum.local,
    bool notify = false,
    bool firstTimeCategoryLoad = false,
  }) async {
    if (_searchController.text.isEmpty) {
      _isSearching = false;
      if (notify) update();
    } else {
      _isSearching = true;
      if (notify) update();
    }

    if (offset == '1') {
      _reviewedOffsetList.clear();
      _offset = 1;
      _reviewedItemList = null;
      _reviewedCategoriesList = null;
      if (firstTimeCategoryLoad) _categoryList = null;
      if (notify) update();
    }

    if (!_reviewedOffsetList.contains(offset)) {
      _reviewedOffsetList.add(offset);

      ItemModel? itemModel = await itemServiceInterface.getReviewedItemList(
        type: _reviewedType,
        source: dataSource,
        offset: _offset,
        search: _searchController.text,
        categoryIds: _selectedCategoryIds,
        filter: _filter,
        rating: _rating,
        minPrice: _selectedMinPrice,
        maxPrice: _selectedMaxPrice,
      );

      _preparedReviewedItems(itemModel, offset, firstTimeCategoryLoad);

      if (dataSource == DataSourceEnum.local) {
        getReviewedItemList(
          notify: notify,
          dataSource: DataSourceEnum.client,
          offset: '1',
        );
      }
    } else {
      if (_isLoading) {
        _isLoading = false;
        update();
      }
    }
  }

  void _preparedReviewedItems(
    ItemModel? itemModel,
    String offset,
    bool firstTimeCategoryLoad,
  ) {
    if (itemModel != null) {
      if (offset == '1') {
        _reviewedItemList = [];
        _reviewedCategoriesList = [];
        if (firstTimeCategoryLoad) _categoryList = [];
      }
      // `items`/`categories` are absent on some endpoints — /items/discounted
      // and /items/popular return only `data` + `pagination`, with no
      // `categories` at all. Force-unwrapping threw here, and because the
      // throw landed before `update()` the section never rebuilt: the list
      // was populated but the UI sat on its shimmer forever.
      _reviewedItemList!.addAll(itemModel.items ?? <Item>[]);
      _reviewedCategoriesList!.addAll(itemModel.categories ?? <Categories>[]);
      if (firstTimeCategoryLoad) _categoryList!.addAll(itemModel.categories ?? <Categories>[]);
      _reviewedPageSize = itemModel.totalSize;
      _isLoading = false;
    }
    update();
  }

  Future<void> getDiscountedItemList({
    required String offset,
    DataSourceEnum dataSource = DataSourceEnum.local,
    bool notify = false,
    bool firstTimeCategoryLoad = false,
  }) async {
    if (_searchController.text.isEmpty) {
      _isSearching = false;
      if (notify) update();
    } else {
      _isSearching = true;
      if (notify) update();
    }

    if (offset == '1') {
      _discountedOffsetList.clear();
      _offset = 1;
      _discountedItemList = null;
      if (firstTimeCategoryLoad) _categoryList = null;
      if (notify) update();
    }

    if (!_discountedOffsetList.contains(offset)) {
      _discountedOffsetList.add(offset);

      ItemModel? itemModel = await itemServiceInterface.getDiscountedItemList(
        type: _discountedType,
        source: dataSource,
        offset: _offset,
        search: _searchController.text,
        categoryIds: _selectedCategoryIds,
        filter: _filter,
        rating: _rating,
        minPrice: _selectedMinPrice,
        maxPrice: _selectedMaxPrice,
      );

      _prepareDiscountedItems(itemModel, offset, firstTimeCategoryLoad);

      if (dataSource == DataSourceEnum.local) {
        getDiscountedItemList(
          notify: notify,
          dataSource: DataSourceEnum.client,
          offset: '1',
        );
      }
    } else {
      if (isLoading) {
        _isLoading = false;
        update();
      }
    }
  }

  void _prepareDiscountedItems(
    ItemModel? itemModel,
    String offset,
    bool firstTimeCategoryLoad,
  ) {
    if (itemModel != null) {
      if (offset == '1') {
        _discountedItemList = [];
        if (firstTimeCategoryLoad) _categoryList = [];
      }
      // `items`/`categories` are absent on some endpoints — /items/discounted
      // and /items/popular return only `data` + `pagination`, with no
      // `categories` at all. Force-unwrapping threw here, and because the
      // throw landed before `update()` the section never rebuilt: the list
      // was populated but the UI sat on its shimmer forever.
      _discountedItemList!.addAll(itemModel.items ?? <Item>[]);
      if (firstTimeCategoryLoad) _categoryList!.addAll(itemModel.categories ?? <Categories>[]);
      _discountedPageSize = itemModel.totalSize;
      _isLoading = false;
    }
    update();
  }

  Future<void> getFeaturedCategoriesItemList(
    bool reload,
    bool notify, {
    DataSourceEnum dataSource = DataSourceEnum.local,
    bool fromRecall = false,
  }) async {
    if (reload) {
      _featuredCategoriesItem = null;
    }
    if (notify) {
      update();
    }
    if (_featuredCategoriesItem == null || reload || fromRecall) {
      if (dataSource == DataSourceEnum.local) {
        _featuredCategoriesItem = await itemServiceInterface
            .getFeaturedCategoriesItemList(dataSource);
        update();
        getFeaturedCategoriesItemList(
          false,
          notify,
          dataSource: DataSourceEnum.client,
          fromRecall: true,
        );
      } else {
        _featuredCategoriesItem = await itemServiceInterface
            .getFeaturedCategoriesItemList(dataSource);
        update();
      }
    }
  }

  Future<void> getRecommendedItemList(
    bool reload,
    String type,
    bool notify, {
    DataSourceEnum dataSource = DataSourceEnum.local,
    bool fromRecall = false,
  }) async {
    if (reload) {
      _recommendedItemList = null;
    }
    if (notify) {
      update();
    }
    if (_recommendedItemList == null || reload || fromRecall) {
      List<Item>? items;
      if (dataSource == DataSourceEnum.local) {
        items = await itemServiceInterface.getRecommendedItemList(
          type,
          dataSource,
        );
        _prepareRecommendedItems(items);

        getRecommendedItemList(
          false,
          type,
          notify,
          dataSource: DataSourceEnum.client,
          fromRecall: true,
        );
      } else {
        items = await itemServiceInterface.getRecommendedItemList(
          type,
          dataSource,
        );
        _prepareRecommendedItems(items);
      }
    }
  }

  void _prepareRecommendedItems(List<Item>? items) {
    if (items != null) {
      _recommendedItemList = [];
      _recommendedItemList!.addAll(items);
      _isLoading = false;
    }
    update();
  }

  Future<void> getBasicMedicine(
    bool reload,
    bool notify, {
    DataSourceEnum dataSource = DataSourceEnum.local,
    bool fromRecall = false,
  }) async {
    if (reload) {
      _basicMedicineModel = null;
    }
    if (notify) {
      update();
    }
    if (_basicMedicineModel == null || reload || fromRecall) {
      if (dataSource == DataSourceEnum.local) {
        _basicMedicineModel = await itemServiceInterface.getBasicMedicine(
          DataSourceEnum.local,
        );
        _isLoading = false;
        update();
        getBasicMedicine(
          false,
          notify,
          fromRecall: true,
          dataSource: DataSourceEnum.client,
        );
      } else {
        _basicMedicineModel = await itemServiceInterface.getBasicMedicine(
          DataSourceEnum.client,
        );
        _isLoading = false;
        update();
      }
    }
  }

  Future<void> getConditionsWiseItem(int id, bool notify, {
    DataSourceEnum dataSource = DataSourceEnum.local, bool fromRecall = false,
  }) async {
    if (notify && !fromRecall) {
      _conditionWiseProduct = null;
      update();
    }
    if (dataSource == DataSourceEnum.local) {
      final List<Item>? cached = await itemServiceInterface.getConditionsWiseItems(id, source: DataSourceEnum.local);
      _prepareConditionWiseProduct(cached);
      await getConditionsWiseItem(id, notify, dataSource: DataSourceEnum.client, fromRecall: true);
    } else {
      final List<Item>? fresh = await itemServiceInterface.getConditionsWiseItems(id, source: DataSourceEnum.client);
      _prepareConditionWiseProduct(fresh);
      _isLoading = false;
    }
  }

  void _prepareConditionWiseProduct(List<Item>? items) {
    if (items != null) {
      _conditionWiseProduct = [];
      _conditionWiseProduct!.addAll(items);
    }
    update();
  }

  Future<void> getCommonConditions(bool notify, {
    DataSourceEnum dataSource = DataSourceEnum.local, bool fromRecall = false,
  }) async {
    if (_isCommonConditionsLoading && !fromRecall) return;
    _isCommonConditionsLoading = true;

    if (dataSource == DataSourceEnum.local) {
      final List<CommonConditionModel>? cached = await itemServiceInterface.getCommonConditions(source: DataSourceEnum.local);
      _prepareCommonConditions(cached);
      _isCommonConditionsLoading = false;
      await getCommonConditions(notify, dataSource: DataSourceEnum.client, fromRecall: true);
    } else {
      final List<CommonConditionModel>? fresh = await itemServiceInterface.getCommonConditions(source: DataSourceEnum.client);
      _prepareCommonConditions(fresh);
      _isLoading = false;
      _isCommonConditionsLoading = false;
      if (_commonConditions != null && _commonConditions!.isNotEmpty && _conditionWiseProduct == null) {
        await getConditionsWiseItem(_commonConditions![_selectedCommonCondition].id!, false);
      }
    }
  }

  void _prepareCommonConditions(List<CommonConditionModel>? conditions) {
    if (conditions != null) {
      _commonConditions = [];
      _commonConditions!.addAll(conditions);
    }
    update();
  }

  Future<void> getItemDetails({
    required int itemId,
    CartModel? cart,
    bool isCampaign = false,
  }) async {
    _item = null;
    _itemReviewModel = null;
    _item = await itemServiceInterface.getItemDetails(itemId, isCampaign);

    if (_item != null) {
      initData(_item, cart);
      setExistInCart(_item, _selectedVariations);
    }

    update();
  }

  Future<void> getItemReviews({
    required int itemId,
    int limit = 100,
    int offset = 1,
    bool reload = false,
  }) async {
    if (reload) {
      _itemReviewModel = null;
    }
    _isItemReviewLoading = true;
    update();

    ItemReviewModel? itemReviewModel = await itemServiceInterface
        .getItemReviews(itemId: itemId, limit: limit, offset: offset);
    if (itemReviewModel != null) {
      _itemReviewModel = itemReviewModel;
    }

    _isItemReviewLoading = false;
    update();
  }

  void initData(Item? item, CartModel? cart) {
    _variationIndex = [];
    _addOnQtyList = [];
    _addOnActiveList = [];
    _selectedVariations = [];
    _collapseVariation = [];
    if (cart != null) {
      _quantity = cart.quantity;
      _addOnActiveList.addAll(
        itemServiceInterface.initializeCartAddonActiveList(
          cart.addOnIds,
          item!.addOns,
        ),
      );
      _addOnQtyList.addAll(
        itemServiceInterface.initializeCartAddonsQtyList(
          cart.addOnIds,
          item.addOns,
        ),
      );

      if (ModuleHelper.getModuleConfig(item.moduleType).newVariation!) {
        _selectedVariations.addAll(cart.foodVariations!);
        _collapseVariation.addAll(
          itemServiceInterface.collapseVariation(item.foodVariations!),
        );
      } else {
        _variationIndex = itemServiceInterface.initializeCartVariationIndexes(
          cart.variation,
          item.choiceOptions,
        );
      }
    } else {
      if (ModuleHelper.getModuleConfig(item!.moduleType).newVariation!) {
        _selectedVariations.addAll(
          itemServiceInterface.initializeSelectedVariation(item.foodVariations),
        );
        _collapseVariation.addAll(
          itemServiceInterface.initializeCollapseVariation(item.foodVariations),
        );
      } else {
        _variationIndex = itemServiceInterface.initializeVariationIndexes(
          item.choiceOptions,
        );
      }
      _quantity = 1;
      _addOnActiveList.addAll(
        itemServiceInterface.initializeAddonActiveList(item.addOns),
      );
      _addOnQtyList.addAll(
        itemServiceInterface.initializeAddonQtyList(item.addOns),
      );

      setExistInCart(item, _selectedVariations, notify: true);
    }
  }

  void cartIndexSet() {
    _cartIndex = -1;
  }

  Future<int> setExistInCart(
    Item? item,
    List<List<bool?>>? selectedVariations, {
    bool notify = false,
  }) async {
    String variationType = await itemServiceInterface.prepareVariationType(
      item!.choiceOptions,
      _variationIndex,
    );

    if (ModuleHelper.getModuleConfig(
      ModuleHelper.getModule() != null
          ? ModuleHelper.getModule()!.moduleType
          : ModuleHelper.getCacheModule()!.moduleType,
    ).newVariation!) {
      _cartIndex = await itemServiceInterface.isExistInCartForBottomSheet(
        Get.find<CartController>().cartList,
        item.id,
        null,
        selectedVariations,
      );
    } else {
      _cartIndex = Get.find<CartController>().isExistInCart(
        item.id,
        variationType,
        false,
        null,
      );
    }

    if (_cartIndex != -1) {
      _quantity = Get.find<CartController>().cartList[_cartIndex].quantity;
      _addOnActiveList = itemServiceInterface.initializeCartAddonActiveList(
        Get.find<CartController>().cartList[_cartIndex].addOnIds,
        item.addOns,
      );
      _addOnQtyList = itemServiceInterface.initializeCartAddonsQtyList(
        Get.find<CartController>().cartList[_cartIndex].addOnIds,
        item.addOns,
      );
    } else {
      _quantity = 1;
    }
    if (notify) {
      update();
    }
    return _cartIndex;
  }

  void setAddOnQuantity(bool isIncrement, int index) {
    _addOnQtyList[index] = itemServiceInterface.setAddOnQuantity(
      isIncrement,
      _addOnQtyList[index]!,
    );
    update();
  }

  Future<void> setQuantity(
    bool isIncrement,
    int? stock,
    int? quantityLimit, {
    bool getxSnackBar = false,
  }) async {
    _quantity = await itemServiceInterface.setQuantity(
      isIncrement,
      Get.find<SplashController>().configModel!.moduleConfig!.module!.stock!,
      stock,
      _quantity!,
      quantityLimit,
      getxSnackBar: getxSnackBar,
    );
    update();
  }

  void setCartVariationIndex(int index, int i, Item? item) {
    _variationIndex![index] = i;
    _quantity = 1;
    setExistInCart(item, _selectedVariations);
    update();
  }

  void showMoreSpecificSection(int index) {
    _collapseVariation[index] = !_collapseVariation[index];
    update();
  }

  void setNewCartVariationIndex(int index, int i, Item item) {
    _selectedVariations = itemServiceInterface.setNewCartVariationIndex(
      index,
      i,
      item.foodVariations!,
      _selectedVariations,
    );
    setExistInCart(item, _selectedVariations);
    // if(!item.foodVariations![index].multiSelect!) {
    //   for(int j = 0; j < _selectedVariations[index].length; j++) {
    //     if(item.foodVariations![index].required!){
    //       _selectedVariations[index][j] = j == i;
    //     }else{
    //       if(_selectedVariations[index][j]!){
    //         _selectedVariations[index][j] = false;
    //       }else{
    //         _selectedVariations[index][j] = j == i;
    //       }
    //     }
    //   }
    // } else {
    //   if(!_selectedVariations[index][i]! && selectedVariationLength(_selectedVariations, index) >= item.foodVariations![index].max!) {
    //     showCustomSnackBar(
    //       '${'maximum_variation_for'.tr} ${item.foodVariations![index].name} ${'is'.tr} ${item.foodVariations![index].max}',
    //       getXSnackBar: true,
    //     );
    //   }else {
    //     _selectedVariations[index][i] = !_selectedVariations[index][i]!;
    //   }
    // }
    update();
  }

  int selectedVariationLength(List<List<bool?>> selectedVariations, int index) {
    return itemServiceInterface.selectedVariationLength(
      selectedVariations,
      index,
    );
  }

  void addAddOn(bool isAdd, int index) {
    _addOnActiveList[index] = isAdd;
    update();
  }

  void setImageIndex(int index, bool notify) {
    _imageIndex = index;
    if (notify) {
      update();
    }
  }

  void setSelect(int select, bool notify) {
    _productSelect = select;
    if (notify) {
      update();
    }
  }

  void setImageSliderIndex(int index) {
    _imageSliderIndex = index;
    update();
  }

  double? getStartingPrice(Item item) {
    return itemServiceInterface.getStartingPrice(item);
  }

  bool isAvailable(Item item) {
    return DateConverter.isAvailable(
      item.availableTimeStarts,
      item.availableTimeEnds,
    );
  }

  double? getDiscount(Item item) => item.discount;

  String? getDiscountType(Item item) => item.discountType;

  void navigateToItemPage(
    Item? item,
    BuildContext context, {
    bool inStore = false,
    bool isCampaign = false,
    int? availableStock,
    // bool inNewDesign = true,
  }) {
    if (item!.moduleType == AppConstants.ecommerce) {
      Get.toNamed(
        RouteHelper.getItemDetailsRoute(
          item.id,
          inStore,
          item.name!,
          slug: item.slug ?? '',
          isCampaign: isCampaign,
        ),
        arguments: ItemDetailsNewScreen(
          itemId: item.id!,
          inStorePage: inStore,
          isCampaign: isCampaign,
        ),
      );
    } else {
      if (ResponsiveHelper.isMobile(context)) {
        // Only the sheet being replaced — the open flag stays true under a pushed page.
        if(Get.rawRoute is GetModalBottomSheetRoute) {
          Get.back();
        }
        Get.bottomSheet(
          ItemNewBottomSheet(
            itemId: item.id!,
            inStorePage: inStore,
            isCampaign: isCampaign,
            item: item,
            availableStock: availableStock,
          ),
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          enableDrag: false,
        );
      } else {
        Get.dialog(
          Dialog(
            child: ItemNewBottomSheet(
              itemId: item.id!,
              inStorePage: inStore,
              isCampaign: isCampaign,
              item: item,
              availableStock: availableStock,
            ),
          ),
        );
      }
    }
  }

  Future<void> itemDirectlyAddToCart(
    Item? item,
    BuildContext context, {
    bool inStore = false,
    bool isCampaign = false,
    int? availableStock,
  }) async {
    if (item?.id == null || !_directAddsInFlight.add(item!.id!)) return;

    try {
      final int? variants = item.hasVariant;
      // The menu and list payloads already say whether the item has options.
      // Opening the sheet (or adding) without a details round-trip is what
      // makes the + respond immediately. Unknown payloads still load details.
      if (variants != null && variants > 0) {
        if (!context.mounted) return;
        navigateToItemPage(item, context, inStore: inStore, isCampaign: isCampaign, availableStock: availableStock);
        return;
      }
      if (variants == 0) {
        _item = item;
        await _doAddToCart(isCampaign, availableStock);
        return;
      }

      await getItemDetails(itemId: item.id!, isCampaign: isCampaign);
      if (_item == null) return;
      if (((_item!.foodVariations != null && _item!.foodVariations!.isEmpty) &&
              _item?.moduleType == AppConstants.food) ||
          (_item?.variations != null &&
              _item!.variations!.isEmpty &&
              _item?.moduleType != AppConstants.food)) {
        await _doAddToCart(isCampaign, availableStock);
      } else {
        if (!context.mounted) return;
        navigateToItemPage(_item, context, inStore: inStore, isCampaign: isCampaign, availableStock: availableStock);
      }
    } catch (_) {
      // intentionally swallowed — callers rely on snackbars for error feedback
    } finally {
      _directAddsInFlight.remove(item.id);
    }
  }

  Future<void> _doAddToCart(bool isCampaign, [int? availableStock]) async {
    final Item item = _item!;
    final double price = item.price ?? 0;
    final int? storeId = item.storeId;
    final OnlineCart onlineCart = OnlineCart(
      null,
      isCampaign ? null : item.id,
      isCampaign ? item.id : null,
      price.toString(),
      '',
      null,
      ModuleHelper.getModuleConfig(item.moduleType).newVariation! ? [] : null,
      1,
      [],
      [],
      [],
      'Item',
    );
    final int? itemStock = item.stock;
    final int stock = availableStock != null && itemStock != null && availableStock < itemStock ? availableStock : (itemStock ?? 0);
    final bool tracksStock = availableStock != null || Get.find<SplashController>().configModel!.moduleConfig!.module!.stock!;
    if (tracksStock && itemStock != null && stock <= 0) {
      showCustomSnackBar('out_of_stock'.tr);
      return;
    }

    final CartController cartController = Get.find<CartController>();
    // Show quantity 1 before the request returns. The network call only confirms it.
    final bool staged = cartController.stageDirectAdd(item, isCampaign: isCampaign, stock: stock);
    final bool success = await cartController.addToCartOnline(onlineCart, storeId: storeId, immediate: true);
    if (!success && staged && item.id != null) {
      cartController.unstageDirectAdd(item.id!);
      return;
    }
    if(success) {
      showCustomSnackBar(
        'item_added_to_cart'.tr,
        isError: false,
        actionLabel: 'view_cart'.tr,
        // Pre-select the added item's module tab so the cart doesn't open on a
        // stale module (e.g. after switching modules on the offer page).
        onAction: ()=> Get.to(() => GlobalCartScreen(fromNav: false, initialModuleId: item.moduleId))
      );
    }
  }
}
