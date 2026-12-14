import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/models/module_model.dart';
import 'package:sixam_mart/common/widgets/custom_app_bar.dart';
import 'package:sixam_mart/common/widgets/custom_button.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/common/widgets/custom_loader.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/common/widgets/custom_text_field.dart';
import 'package:sixam_mart/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart/features/language/controllers/language_controller.dart';
import 'package:sixam_mart/features/order/controllers/order_controller.dart';
import 'package:sixam_mart/features/order/domain/models/order_model.dart';
import 'package:sixam_mart/features/order/widgets/order_details_info_widgets/order_item_status_section.dart';
import 'package:sixam_mart/features/rental_module/common/models/trip_details_model.dart';
import 'package:sixam_mart/features/rental_module/rental_order/controllers/taxi_order_controller.dart';
import 'package:sixam_mart/features/rental_module/rental_order/screens/taxi_order_details_screen.dart';
import 'package:sixam_mart/features/ride_share_module/ride_location/domain/models/ride_details_model.dart';
import 'package:sixam_mart/features/ride_share_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart/features/ride_share_module/ride_order/screens/ride_order_complete_screen.dart';
import 'package:sixam_mart/features/ride_share_module/ride_payment/screens/ride_payment_screen.dart';
import 'package:sixam_mart/features/service_module/booking_details/controllers/booking_controller.dart';
import 'package:sixam_mart/features/service_module/booking_details/domain/models/booking_model.dart';
import 'package:sixam_mart/features/service_module/booking_details/domain/services/booking_service_interface.dart';
import 'package:sixam_mart/features/service_module/common/widgets/rebook_button.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/custom_validator.dart';
import 'package:sixam_mart/helper/date_converter.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/helper/module_helper.dart';
import 'package:sixam_mart/helper/price_converter.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/helper/string_extension.dart';
import 'package:sixam_mart/helper/validate_check.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

enum _OrderFilter { all, running, history }

enum _ModuleKind { regular, taxi, ride, service }

List<ModuleModel> _visibleModulesFrom(SplashController splash) {
  return splash.moduleList ?? <ModuleModel>[];
}

_ModuleKind _kindOf(ModuleModel? module) {
  switch (module?.moduleType) {
    case AppConstants.taxi: return _ModuleKind.taxi;
    case AppConstants.ride: return _ModuleKind.ride;
    case AppConstants.service: return _ModuleKind.service;
    default:                return _ModuleKind.regular;
  }
}

ActionPane _deleteActionPane(BuildContext context, Future<void> Function() onDelete) {
  return ActionPane(
    motion: const ScrollMotion(),
    extentRatio: 0.2,
    children: [
      SlidableAction(
        onPressed: (_) => onDelete(),
        backgroundColor: Theme.of(context).colorScheme.error.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        foregroundColor: Theme.of(context).colorScheme.error,
        icon: CupertinoIcons.delete,
      ),
    ],
  );
}

class MyOrderScreen extends StatefulWidget {
  final Function()? onBackPressed;
  const MyOrderScreen({super.key, this.onBackPressed});

  @override
  State<MyOrderScreen> createState() => _MyOrderScreenState();
}

class _MyOrderScreenState extends State<MyOrderScreen> {
  static const int _pageLimit = 10;

  _OrderFilter _selectedFilter = _OrderFilter.all;
  int _selectedVisibleIndex = 0;
  bool _isLoggedIn = AuthHelper.isLoggedIn();

  final ScrollController _scrollController = ScrollController();
  final Map<String, List<int>> _loadedPagesByKey = <String, List<int>>{};
  bool _isPaginating = false;
  bool _isLoadingFirstPage = false;

  @override
  void initState() {
    super.initState();
    if(!_isLoggedIn) return;

    _scrollController.addListener(_onScroll);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final SplashController splash = Get.find<SplashController>();
    final List<ModuleModel> visibleModules = _visibleModulesFrom(splash);

    if(visibleModules.isNotEmpty) {
      // The tab index reads 0 for a module reached any way but a dashboard tab.
      final ModuleModel? currentModule = splash.module ?? _moduleAtSplashIndex(splash, splash.selectedModuleIndex);
      int matchIndex = -1;
      if(currentModule != null) {
        matchIndex = visibleModules.indexWhere((ModuleModel m) => m.id == currentModule.id);
      }
      _selectedVisibleIndex = matchIndex >= 0 ? matchIndex : 0;

      if(matchIndex < 0) {
        await splash.setModule(visibleModules[_selectedVisibleIndex], notify: false);
      }
    }

    _coerceFilterForActiveKind();
    if(mounted) _loadFirstPageForActiveKind(_selectedFilter);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  OrderListType _apiTypeOf(_OrderFilter filter) => switch(filter) {
    _OrderFilter.all => OrderListType.all,
    _OrderFilter.running => OrderListType.running,
    _OrderFilter.history => OrderListType.previous,
  };

  BookingListType _bookingApiTypeOf(_OrderFilter filter) => switch(filter) {
    _OrderFilter.all => BookingListType.all,
    _OrderFilter.running => BookingListType.running,
    _OrderFilter.history => BookingListType.previous,
  };

  ModuleModel? _moduleAtSplashIndex(SplashController splash, int splashIndex) {
    if(splashIndex <= 0) return null;
    final int moduleIndex = splashIndex - 1;
    if(splash.moduleList == null || moduleIndex >= splash.moduleList!.length) return null;
    return splash.moduleList![moduleIndex];
  }

  ModuleModel? get _activeModule {
    final List<ModuleModel> visible = _visibleModulesFrom(Get.find<SplashController>());
    if(visible.isEmpty || _selectedVisibleIndex >= visible.length) return null;
    return visible[_selectedVisibleIndex];
  }

  int? get _activeModuleId => _activeModule?.id;

  _ModuleKind get _activeKind => _kindOf(_activeModule);

  String get _pageKey => '${_activeKind.name}-${_activeKind == _ModuleKind.regular ? (_activeModuleId ?? 0) : 0}-${_selectedFilter.name}';

  void _coerceFilterForActiveKind() {
    if((_activeKind == _ModuleKind.taxi || _activeKind == _ModuleKind.ride) && _selectedFilter == _OrderFilter.all) {
      _selectedFilter = _OrderFilter.running;
    }
  }

  Future<void> _loadFirstPageForActiveKind(_OrderFilter filter, {bool clearVisible = false}) async {
    _loadedPagesByKey[_pageKey] = <int>[1];
    _isLoadingFirstPage = true;
    if(mounted) setState(() {});
    try {
      switch(_activeKind) {
        case _ModuleKind.regular:
          await Get.find<OrderController>().getOrders(_apiTypeOf(filter), 1, isUpdate: clearVisible, moduleId: _activeModuleId);
        case _ModuleKind.taxi:
          await Get.find<TaxiOrderController>().getTripList(1, isUpdate: clearVisible, isRunning: filter != _OrderFilter.history);
        case _ModuleKind.ride:
          await Get.find<RideController>().getRideList(1, isUpdate: clearVisible, isRunning: filter != _OrderFilter.history);
        case _ModuleKind.service:
          await Get.find<BookingController>().getBookings(_bookingApiTypeOf(filter), 1, isUpdate: clearVisible);
      }
    } finally {
      if(mounted) setState(() => _isLoadingFirstPage = false);
    }
  }

  Future<void> _onRefresh() => _loadFirstPageForActiveKind(_selectedFilter);

  void _selectFilter(_OrderFilter filter) {
    if(_selectedFilter == filter) return;
    if((_activeKind == _ModuleKind.taxi || _activeKind == _ModuleKind.ride) && filter == _OrderFilter.all) return;
    setState(() => _selectedFilter = filter);
    _loadFirstPageForActiveKind(filter, clearVisible: true);
  }

  Future<void> _onModuleSelected(int visibleIndex, ModuleModel module) async {
    if(visibleIndex == _selectedVisibleIndex) return;

    // Point the header at the picked module so order details resolve to it, but do
    // NOT change the dashboard's selected module index — returning Home stays put.
    // The order list itself is fetched with an explicit moduleId.
    await Get.find<SplashController>().setModule(module, notify: false);

    if(!mounted) return;
    _loadedPagesByKey.clear();
    Get.find<OrderController>().clearAllOrderModels(notify: false);
    setState(() => _selectedVisibleIndex = visibleIndex);
    _coerceFilterForActiveKind();
    _loadFirstPageForActiveKind(_selectedFilter, clearVisible: true);
  }

  // Returns the (totalSize, currentPage) for the active kind + filter,
  // so pagination math works the same way for orders, trips, and rides.
  ({int? totalSize, int currentPage}) _paginationStateForActiveKind() {
    switch(_activeKind) {
      case _ModuleKind.regular:
        final PaginatedOrderModel? model = Get.find<OrderController>().orderModelOf(_apiTypeOf(_selectedFilter));
        return (totalSize: model?.totalSize, currentPage: ((model?.offset ?? 1)).toInt());
      case _ModuleKind.taxi:
        final TaxiOrderController c = Get.find<TaxiOrderController>();
        final bool running = _selectedFilter != _OrderFilter.history;
        final dynamic m = running ? c.tripModel : c.tripHistoryModel;
        return (totalSize: m?.totalSize as int?, currentPage: (m?.offset as int?) ?? 1);
      case _ModuleKind.ride:
        final RideController c = Get.find<RideController>();
        final bool running = _selectedFilter != _OrderFilter.history;
        final dynamic m = running ? c.runningRideList : c.historyRideList;
        return (totalSize: m?.totalSize as int?, currentPage: int.tryParse((m?.offset as String?) ?? '1') ?? 1);
      case _ModuleKind.service:
        final PaginatedBookingModel? model = Get.find<BookingController>().bookingModelOf(_bookingApiTypeOf(_selectedFilter));
        return (totalSize: model?.totalSize, currentPage: model?.offset ?? 1);
    }
  }

  void _onScroll() {
    if(!_scrollController.hasClients || _isPaginating) return;
    if(_scrollController.position.pixels < _scrollController.position.maxScrollExtent) return;

    final state = _paginationStateForActiveKind();
    if(state.totalSize == null) return;

    final List<int> loaded = _loadedPagesByKey[_pageKey] ??= <int>[1];
    final int currentPage = loaded.isEmpty ? 0 : loaded.reduce((a, b) => a > b ? a : b);
    final int totalPages = (state.totalSize! / _pageLimit).ceil();
    final int nextPage = currentPage + 1;
    if(nextPage > totalPages || loaded.contains(nextPage)) return;

    setState(() {
      _isPaginating = true;
      loaded.add(nextPage);
    });

    Future<void> request;
    switch(_activeKind) {
      case _ModuleKind.regular:
        request = Get.find<OrderController>().getOrders(_apiTypeOf(_selectedFilter), nextPage, isUpdate: true, moduleId: _activeModuleId);
      case _ModuleKind.taxi:
        request = Get.find<TaxiOrderController>().getTripList(nextPage, isUpdate: true, isRunning: _selectedFilter != _OrderFilter.history);
      case _ModuleKind.ride:
        request = Get.find<RideController>().getRideList(nextPage, isUpdate: true, isRunning: _selectedFilter != _OrderFilter.history);
      case _ModuleKind.service:
        request = Get.find<BookingController>().getBookings(_bookingApiTypeOf(_selectedFilter), nextPage, isUpdate: true);
    }
    request.whenComplete(() {
      if(mounted) setState(() => _isPaginating = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    _isLoggedIn = AuthHelper.isLoggedIn();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color page = isDark ? context.appColors.background : context.appColors.card;

    if(!_isLoggedIn) {
      return Scaffold(
        backgroundColor: page,
        appBar: CustomAppBar(title: 'my_orders'.tr, onBackPressed: widget.onBackPressed),
        body: const SafeArea(
          bottom: false,
          child: Column(children: [
            Expanded(child: _GuestTrackOrderView()),
          ]),
        ),
      );
    }

    final double bottomNavClearance = 62 + Dimensions.paddingSizeDefault + MediaQuery.of(context).padding.bottom + Dimensions.paddingSizeDefault;

    return Scaffold(
      backgroundColor: page,
      appBar: CustomAppBar(title: 'my_orders'.tr, onBackPressed: widget.onBackPressed),
      body: SafeArea(
        bottom: false,
        child: _buildBodyForActiveKind(bottomNavClearance),
      ),
    );
  }

  Widget _buildBodyForActiveKind(double bottomNavClearance) {
    switch(_activeKind) {
      case _ModuleKind.regular:
        return GetBuilder<OrderController>(builder: (orderController) {
          final PaginatedOrderModel? model = orderController.orderModelOf(_apiTypeOf(_selectedFilter));
          final List<OrderModel> orders = _ordersFor(orderController, _selectedFilter);
          final List<_DateGroup<OrderModel>> grouped = _groupByDate<OrderModel>(orders, (o) => o.createdAt);
          return _buildScroll(
            count: model?.totalSize ?? 0,
            isEmpty: grouped.isEmpty,
            emptyText: 'no_order_found'.tr,
            buildCard: (OrderModel order) => order.orderType == 'parcel'
                ? _ParcelOrderItemCard(orderModel: order, onConfirmDelete: () => _confirmDeleteOrder(order))
                : _OrderItemCard(orderModel: order, onConfirmDelete: () => _confirmDeleteOrder(order)),
            groups: grouped,
            bottomClearance: bottomNavClearance,
          );
        });
      case _ModuleKind.taxi:
        return GetBuilder<TaxiOrderController>(builder: (taxiController) {
          final bool running = _selectedFilter != _OrderFilter.history;
          final dynamic model = running ? taxiController.tripModel : taxiController.tripHistoryModel;
          final List<TripDetailsModel> trips = List<TripDetailsModel>.from((model?.trips as List?) ?? const <TripDetailsModel>[]);
          trips.sort((a, b) => _compareDescByCreatedAt(a.createdAt, b.createdAt));
          final List<_DateGroup<TripDetailsModel>> grouped = _groupByDate<TripDetailsModel>(trips, (t) => t.createdAt);
          return _buildScroll(
            count: (model?.totalSize as int?) ?? 0,
            isEmpty: grouped.isEmpty,
            emptyText: 'no_trip_found'.tr,
            buildCard: (TripDetailsModel trip) => _TripItemCard(trip: trip, onConfirmDelete: () => _confirmDeleteTrip(trip)),
            groups: grouped,
            bottomClearance: bottomNavClearance,
          );
        });
      case _ModuleKind.ride:
        return GetBuilder<RideController>(builder: (rideController) {
          final bool running = _selectedFilter != _OrderFilter.history;
          final dynamic model = running ? rideController.runningRideList : rideController.historyRideList;
          final List<RideDetails> rides = List<RideDetails>.from((model?.data as List?) ?? const <RideDetails>[]);
          rides.sort((a, b) => _compareDescByCreatedAt(a.createdAt, b.createdAt));
          final List<_DateGroup<RideDetails>> grouped = _groupByDate<RideDetails>(rides, (r) => r.createdAt);
          return _buildScroll(
            count: (model?.totalSize as int?) ?? 0,
            isEmpty: grouped.isEmpty,
            emptyText: 'no_ride_found'.tr,
            buildCard: (RideDetails ride) => _RideItemCard(ride: ride, onConfirmDelete: () => _confirmDeleteRide(ride)),
            groups: grouped,
            bottomClearance: bottomNavClearance,
          );
        });
      case _ModuleKind.service:
        return GetBuilder<BookingController>(builder: (bookingController) {
          final PaginatedBookingModel? model = bookingController.bookingModelOf(_bookingApiTypeOf(_selectedFilter));
          final List<BookingModel> bookings = List<BookingModel>.from(model?.bookings ?? <BookingModel>[]);
          bookings.sort((a, b) => _compareDescByCreatedAt(a.createdAt, b.createdAt));
          final List<_DateGroup<BookingModel>> grouped = _groupByDate<BookingModel>(bookings, (b) => b.createdAt);
          return _buildScroll(
            count: model?.totalSize ?? 0,
            isEmpty: grouped.isEmpty,
            emptyText: 'no_booking_found'.tr,
            buildCard: (BookingModel booking) => _BookingItemCard(bookingModel: booking, onConfirmDelete: () => _confirmDeleteBooking(booking)),
            groups: grouped,
            bottomClearance: bottomNavClearance,
          );
        });
    }
  }

  Widget _buildScroll<T>({required int count, required bool isEmpty, required String emptyText, required Widget Function(T item) buildCard, required List<_DateGroup<T>> groups, required double bottomClearance,}) {
    final List<_FlatRow<T>> rows = _flattenGroups<T>(groups);
    return RefreshIndicator.adaptive(
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [

          SliverToBoxAdapter(
            child: _SolidBar(
              color: Theme.of(context).cardColor,
              child: _OrderModuleTabs(
                selectedVisibleIndex: _selectedVisibleIndex,
                onModuleSelected: _onModuleSelected,
              ),
            ),
          ),

          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedHeaderDelegate(
              height: _OrderTypeFilterBar.height,
              child: _OrderTypeFilterBar(
                selected: _selectedFilter,
                count: count,
                onSelected: _selectFilter,
                showAllChip: _activeKind == _ModuleKind.regular || _activeKind == _ModuleKind.service,
                kind: _activeKind,
              ),
            ),
          ),

          if(_isLoadingFirstPage && isEmpty) const SliverToBoxAdapter(child: _OrderListShimmer())
          else if(isEmpty) SliverFillRemaining(hasScrollBody: false, child: _EmptyOrderView(text: emptyText))
          else SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final _FlatRow<T> row = rows[index];
              switch(row.kind) {
                case _RowKind.band:
                  return _OrderDateBand(label: row.label!);
                case _RowKind.card:
                  return buildCard(row.item as T);
              }
            },
          ),

          if(_isPaginating) const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
              child: Center(child: SizedBox(
                height: 24, width: 24,
                child: CircularProgressIndicator.adaptive(strokeWidth: 2.5),
              )),
            ),
          ),
        ],
      ),
    );
  }

  int _compareDescByCreatedAt(String? a, String? b) {
    final DateTime? da = _parseCreatedAt(a);
    final DateTime? db = _parseCreatedAt(b);
    if(da == null && db == null) return 0;
    if(da == null) return 1;
    if(db == null) return -1;
    return db.compareTo(da);
  }

  List<OrderModel> _ordersFor(OrderController controller, _OrderFilter filter) {
    final PaginatedOrderModel? model = switch(filter) {
      _OrderFilter.all => controller.allOrderModel,
      _OrderFilter.running => controller.runningOrderModel,
      _OrderFilter.history => controller.historyOrderModel,
    };
    final List<OrderModel> orders = List<OrderModel>.from(model?.orders ?? <OrderModel>[]);
    orders.sort((a, b) => _compareDescByCreatedAt(a.createdAt, b.createdAt));
    return orders;
  }

  List<_DateGroup<T>> _groupByDate<T>(List<T> items, String? Function(T) createdAtOf) {
    final Map<String, List<T>> map = <String, List<T>>{};
    final List<String> orderedKeys = <String>[];
    for(final T item in items) {
      final String key = _dateKey(createdAtOf(item));
      if(!map.containsKey(key)) {
        map[key] = <T>[];
        orderedKeys.add(key);
      }
      map[key]!.add(item);
    }
    return orderedKeys
        .map((key) => _DateGroup<T>(dateLabel: _dateLabelOf(key), items: map[key]!))
        .toList();
  }

  String _dateKey(String? createdAt) {
    final DateTime? date = _parseCreatedAt(createdAt);
    if(date == null) return '';
    return DateConverter.dateToDate(date);
  }

  String _dateLabelOf(String key) {
    if(key.isEmpty) return '';
    try {
      final DateTime date = DateTime.parse(key);
      final DateTime now = DateTime.now();
      final DateTime today = DateTime(now.year, now.month, now.day);
      final DateTime yesterday = today.subtract(const Duration(days: 1));
      final DateTime target = DateTime(date.year, date.month, date.day);
      if(target == today) return 'today'.tr;
      if(target == yesterday) return 'yesterday'.tr;
      return DateConverter.dateToReadableDate(date);
    } catch(_) {
      return key;
    }
  }

  DateTime? _parseCreatedAt(String? value) {
    if(value == null || value.isEmpty) return null;
    try {
      return DateTime.parse(value).toLocal();
    } catch(_) {
      try {
        return DateConverter.dateTimeStringToDate(value);
      } catch(_) {
        return null;
      }
    }
  }

  Future<bool> _confirmDeleteOrder(OrderModel order) async {
    final bool? confirmed = await Get.dialog<bool>(
      _DeleteOrderConfirmDialog(
        title: order.orderType != "parcel" ? 'delete_order_question'.tr : 'Delete this parcel?'.tr,
        subtitle: order.id != null ? 'Order #${order.id}' : '',
      ),
      barrierDismissible: true,
    );
    if(confirmed != true) return false;

    Get.dialog(const CustomLoaderWidget(), barrierDismissible: false);
    final bool ok = await Get.find<OrderController>().deleteOrder(order.id);
    if(Get.isDialogOpen ?? false) Get.back();

    if(!ok) {
      showCustomSnackBar('failed_to_delete_order'.tr);
      return false;
    }
    return true;
  }

  Future<bool> _confirmDeleteTrip(TripDetailsModel trip) async {
    final bool? confirmed = await Get.dialog<bool>(
      _DeleteOrderConfirmDialog(
        title: 'delete_trip_question'.tr,
        subtitle: trip.id != null ? '${'trip_id'.tr} #${trip.id}' : '',
      ),
      barrierDismissible: true,
    );
    if(confirmed != true) return false;

    Get.dialog(const CustomLoaderWidget(), barrierDismissible: false);
    final bool ok = await Get.find<TaxiOrderController>().deleteTrip(trip.id);
    if(Get.isDialogOpen ?? false) Get.back();

    if(!ok) {
      showCustomSnackBar('failed_to_delete_trip'.tr);
      return false;
    }
    return true;
  }

  Future<bool> _confirmDeleteRide(RideDetails ride) async {
    final bool? confirmed = await Get.dialog<bool>(
      _DeleteOrderConfirmDialog(
        title: 'delete_ride_question'.tr,
        subtitle: ride.refId != null ? '${'ride_id'.tr} #${ride.refId}' : '',
      ),
      barrierDismissible: true,
    );
    if(confirmed != true) return false;

    Get.dialog(const CustomLoaderWidget(), barrierDismissible: false);
    final bool ok = await Get.find<RideController>().deleteRide(ride.id);
    if(Get.isDialogOpen ?? false) Get.back();

    if(!ok) {
      showCustomSnackBar('failed_to_delete_ride'.tr);
      return false;
    }
    return true;
  }

  Future<bool> _confirmDeleteBooking(BookingModel booking) async {
    final bool? confirmed = await Get.dialog<bool>(
      _DeleteOrderConfirmDialog(
        title: 'delete_booking_question'.tr,
        subtitle: booking.id != null ? '${'booking'.tr} #${booking.displayId ?? ''}' : '',
      ),
      barrierDismissible: true,
    );
    if(confirmed != true) return false;

    Get.dialog(const CustomLoaderWidget(), barrierDismissible: false);
    final bool ok = await Get.find<BookingController>().deleteBooking(booking.id!);
    if(Get.isDialogOpen ?? false) Get.back();

    if(!ok) {
      showCustomSnackBar('failed_to_delete_booking'.tr);
      return false;
    }
    return true;
  }
}

class _DateGroup<T> {
  final String dateLabel;
  final List<T> items;
  const _DateGroup({required this.dateLabel, required this.items});
}

enum _RowKind { band, card }

class _FlatRow<T> {
  final _RowKind kind;
  final String? label;
  final T? item;

  const _FlatRow.band(this.label) : kind = _RowKind.band, item = null;
  const _FlatRow.card(this.item) : kind = _RowKind.card, label = null;
}

List<_FlatRow<T>> _flattenGroups<T>(List<_DateGroup<T>> groups) {
  final List<_FlatRow<T>> rows = <_FlatRow<T>>[];
  for(final _DateGroup<T> group in groups) {
    rows.add(_FlatRow<T>.band(group.dateLabel));
    for(final T item in group.items) {
      rows.add(_FlatRow<T>.card(item));
    }
  }
  return rows;
}

String _clockLabel(String? value) {
  if(value == null || value.isEmpty) return '';
  try {
    return DateConverter.dateTimeStringToTime(value);
  } catch(_) {
    return '';
  }
}

// Opaque wrapper that prevents underlying scroll content from showing through.
class _SolidBar extends StatelessWidget {
  final Color color;
  final Widget child;
  const _SolidBar({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(color: color, elevation: 0, child: child);
  }
}

class _OrderModuleTabs extends StatelessWidget {
  final int selectedVisibleIndex;
  final void Function(int visibleIndex, ModuleModel module) onModuleSelected;

  const _OrderModuleTabs({required this.selectedVisibleIndex, required this.onModuleSelected});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SplashController>(builder: (splashController) {
      final List<ModuleModel> visibleModules = _visibleModulesFrom(splashController);
      // Hide the strip when there's nothing to switch between (single module active).
      if(visibleModules.length <= 1) return const SizedBox.shrink();

      final int safeSelected = selectedVisibleIndex >= visibleModules.length ? 0 : selectedVisibleIndex;

      final Color primary = Theme.of(context).primaryColor;

      return DefaultTabController(
        key: ValueKey('order-module-tab-$safeSelected-${visibleModules.length}'),
        length: visibleModules.length,
        initialIndex: safeSelected,
        child: SizedBox(
          height: 48,
          child: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 6),
            labelPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            dividerColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            indicator: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            ),
            labelStyle: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall),
            unselectedLabelStyle: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall),
            labelColor: primary,
            unselectedLabelColor: Theme.of(context).disabledColor,
            onTap: (index) => onModuleSelected(index, visibleModules[index]),
            tabs: visibleModules.map((ModuleModel module) {
              return Tab(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  child: Text(
                    _moduleLabel(module.moduleName, module.moduleType ?? ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );
    });
  }

  String _moduleLabel(String? moduleName, String moduleType) {
    if(moduleName != null && moduleName.trim().isNotEmpty) return moduleName;
    if(moduleType == AppConstants.food) return 'food'.tr;
    if(moduleType == AppConstants.grocery) return 'grocery'.tr;
    if(moduleType == AppConstants.ecommerce) return 'ecommerce'.tr;
    if(moduleType == AppConstants.pharmacy) return 'pharmacy'.tr;
    return moduleType;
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

class _OrderTypeFilterBar extends StatelessWidget {
  static const double height = 60;

  final _OrderFilter selected;
  final int count;
  final ValueChanged<_OrderFilter> onSelected;
  final bool showAllChip;
  final _ModuleKind kind;

  const _OrderTypeFilterBar({
    required this.selected, required this.count, required this.onSelected, required this.showAllChip, required this.kind,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color divider = colors.border;
    final Color bar = Theme.of(context).brightness == Brightness.dark
        ? Color.alphaBlend(colors.textSecondary.withValues(alpha: 0.10), colors.background)
        : colors.card;
    final List<(_OrderFilter, String)> tabs = <(_OrderFilter, String)>[
      if(showAllChip) (_OrderFilter.all, 'order_filter_all'.tr),
      (_OrderFilter.running, 'order_filter_running'.tr),
      (_OrderFilter.history, 'order_filter_history'.tr),
    ];
    final String unit = switch(kind) {
      _ModuleKind.taxi => 'trips'.tr,
      _ModuleKind.ride => 'rides'.tr,
      _ModuleKind.service => 'bookings'.tr,
      _ModuleKind.regular => 'orders'.tr,
    };

    return _SolidBar(
      color: bar,
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: _FilterSegments(
                tabs: tabs,
                selected: selected,
                count: count,
                countLabel: '$count $unit',
                onSelected: onSelected,
              ),
            ),
          ),
          Container(height: 1, color: divider),
        ],
      ),
    );
  }
}

class _FilterSegments extends StatelessWidget {
  final List<(_OrderFilter, String)> tabs;
  final _OrderFilter selected;
  final int count;
  final String countLabel;
  final ValueChanged<_OrderFilter> onSelected;

  const _FilterSegments({
    required this.tabs,
    required this.selected,
    required this.count,
    required this.countLabel,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color primary = Theme.of(context).primaryColor;
    final Color track = Color.alphaBlend(colors.textSecondary.withValues(alpha: 0.22), colors.background);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for(final (_OrderFilter filter, String label) in tabs)
              Expanded(
                child: _FilterSegment(
                  label: label,
                  count: filter == selected ? count : null,
                  semanticsLabel: filter == selected ? '$label, $countLabel' : label,
                  isSelected: filter == selected,
                  primary: primary,
                  onTap: () => onSelected(filter),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterSegment extends StatelessWidget {
  final String label;
  final int? count;
  final String semanticsLabel;
  final bool isSelected;
  final Color primary;
  final VoidCallback onTap;

  const _FilterSegment({
    required this.label,
    required this.count,
    required this.semanticsLabel,
    required this.isSelected,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color foreground = isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: isSelected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (isSelected ? robotoBold : robotoMedium).copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: isSelected ? Colors.white : foreground.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                      if(count != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          '$count',
                          style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeExtraSmall,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}




class _OrderDateBand extends StatelessWidget {
  final String label;
  const _OrderDateBand({required this.label});

  @override
  Widget build(BuildContext context) {
    final Color line = Theme.of(context).disabledColor.withAlpha(50);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeLarge,
        Dimensions.paddingSizeSmall,
        Dimensions.paddingSizeLarge,
        Dimensions.paddingSizeSmall,
      ),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: line)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            child: Text(
              label,
              style: robotoMedium.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: line)),
        ],
      ),
    );
  }
}

/// Shared surface for every row on My Orders: a separated card, a full-row
/// tap target, and a swipe-to-delete action when the record is finished.
class _OrderListCard extends StatelessWidget {
  final Key slidableKey;
  final bool canDelete;
  final Future<void> Function() onDelete;
  final VoidCallback onTap;
  final Widget child;

  const _OrderListCard({
    required this.slidableKey,
    required this.canDelete,
    required this.onDelete,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final Color border = context.appColors.border;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault,
        0,
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeSmall,
      ),
      child: Slidable(
        key: slidableKey,
        endActionPane: canDelete ? _deleteActionPane(context, onDelete) : null,
        child: Material(
          color: Theme.of(context).cardColor,
          elevation: 0,
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                border: Border.all(color: border),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderItemCard extends StatelessWidget {
  final OrderModel orderModel;
  final Future<bool> Function() onConfirmDelete;

  const _OrderItemCard({required this.orderModel, required this.onConfirmDelete});

  @override
  Widget build(BuildContext context) {
    final String status = (orderModel.orderStatus ?? '').toLowerCase();
    final bool canDelete = status == 'delivered' || status == 'canceled';
    final List<String> images = _previewImages(orderModel);
    final int itemTotal = orderModel.itemCount ?? orderModel.detailsCount ?? (orderModel.itemsPreview?.length ?? 0);
    final int hidden = itemTotal > images.length ? itemTotal - images.length : 0;
    final List<String> names = (orderModel.itemNames ?? const <String>[])
        .where((String name) => name.trim().isNotEmpty)
        .toList();
    final String summary = names.isNotEmpty
        ? names.join(', ')
        : itemTotal > 0
            ? '$itemTotal ${itemTotal == 1 ? 'item'.tr : 'items'.tr}'
            : '';
    final bool showUnpaid = (orderModel.paymentStatus ?? '') == 'unpaid'
        && orderModel.paymentMethod != 'cash_on_delivery'
        && orderModel.paymentMethod != 'wallet'
        && status != 'canceled';

    return _OrderListCard(
      slidableKey: ValueKey<int?>(orderModel.id),
      canDelete: canDelete,
      onDelete: () async {
        final bool ok = await onConfirmDelete();
        if(ok) Get.find<OrderController>().removeOrderFromList(orderModel.id);
      },
      onTap: () => Get.toNamed(RouteHelper.getOrderDetailsRoute(orderModel.id)),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RoundedThumb(
                  image: orderModel.store?.logoFullUrl ?? '',
                  size: 44,
                  icon: Icons.storefront_outlined,
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (orderModel.store?.name ?? '').trim().isNotEmpty
                            ? orderModel.store!.name!
                            : 'order'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _orderMeta(orderModel),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: robotoRegular.copyWith(
                          fontSize: Dimensions.fontSizeExtraSmall,
                          color: Theme.of(context).disabledColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),
                Text(
                  PriceConverter.convertPrice(orderModel.orderAmount ?? 0),
                  style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
                ),
              ],
            ),

            if(summary.isNotEmpty || images.isNotEmpty) ...[
              const SizedBox(height: Dimensions.paddingSizeSmall),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if(images.isNotEmpty) ...[
                    _OrderItemThumbs(images: images, hiddenCount: hidden),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if(summary.isNotEmpty)
                          Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: robotoMedium.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                            ),
                          ),
                        if(names.isNotEmpty && itemTotal > 0)
                          Text(
                            '$itemTotal ${itemTotal == 1 ? 'item'.tr : 'items'.tr}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: robotoRegular.copyWith(
                              fontSize: Dimensions.fontSizeExtraSmall,
                              color: Theme.of(context).disabledColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],

            if(orderModel.prescriptionOrder == true || showUnpaid) ...[
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
              Text(
                [
                  if(orderModel.prescriptionOrder == true) 'prescription'.tr,
                  if(showUnpaid) 'unpaid'.tr,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: robotoMedium.copyWith(
                  fontSize: Dimensions.fontSizeExtraSmall,
                  color: showUnpaid
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).disabledColor,
                ),
              ),
            ],

            const SizedBox(height: Dimensions.paddingSizeSmall),
            Row(
              children: [
                Flexible(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StatusCard(orderStatus: (orderModel.orderStatus ?? '').tr),
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),
                _OrderActionButton(orderModel: orderModel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

List<String> _previewImages(OrderModel order) {
  final List<ItemsPreview> previews = order.itemsPreview ?? const <ItemsPreview>[];
  return previews
      .map((ItemsPreview item) => item.imageFullUrl ?? '')
      .where((String image) => image.isNotEmpty)
      .take(3)
      .toList();
}

String _orderMeta(OrderModel order) {
  final List<String> parts = <String>[];
  if(order.id != null) parts.add('#${order.id}');
  final String? type = switch(order.orderType) {
    'take_away' => 'pickup'.tr,
    'delivery' => 'delivery'.tr,
    _ => null,
  };
  if(type != null) parts.add(type);
  final bool scheduled = order.scheduled == 1 && (order.scheduleAt ?? '').isNotEmpty;
  final String time = _clockLabel(scheduled ? order.scheduleAt : order.createdAt);
  if(scheduled && time.isNotEmpty) {
    parts.add('${'scheduled_at'.tr} $time');
  } else if(time.isNotEmpty) {
    parts.add(time);
  }
  return parts.join(' · ');
}

class _RoundedThumb extends StatelessWidget {
  final String image;
  final double size;
  final IconData icon;

  const _RoundedThumb({required this.image, required this.size, required this.icon});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
      child: SizedBox(
        height: size,
        width: size,
        child: image.isEmpty
            ? ColoredBox(
                color: Theme.of(context).disabledColor.withAlpha(28),
                child: Icon(icon, size: size * 0.46, color: Theme.of(context).disabledColor),
              )
            : CustomImage(
                image: image,
                fit: BoxFit.cover,
                cacheWidth: ImageCacheHelper.pixels(context, size),
                cacheHeight: ImageCacheHelper.pixels(context, size),
              ),
      ),
    );
  }
}

class _OrderItemThumbs extends StatelessWidget {
  final List<String> images;
  final int hiddenCount;

  const _OrderItemThumbs({required this.images, required this.hiddenCount});

  static const double _size = 42;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for(int i = 0; i < images.length; i++) ...[
          if(i > 0) const SizedBox(width: 6),
          _RoundedThumb(image: images[i], size: _size, icon: Icons.fastfood_outlined),
        ],
        if(hiddenCount > 0) ...[
          const SizedBox(width: 6),
          Container(
            height: _size,
            constraints: const BoxConstraints(minWidth: _size),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withAlpha(24),
              borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
            ),
            child: Text(
              '+$hiddenCount',
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall),
            ),
          ),
        ],
      ],
    );
  }
}

class _OrderActionButton extends StatelessWidget {
  final OrderModel orderModel;
  const _OrderActionButton({required this.orderModel});

  static const Set<String> _trackable = <String>{
    'confirmed', 'accepted', 'processing', 'handover',
    'picked_up', 'out_for_delivery',
  };

  @override
  Widget build(BuildContext context) {
    final String status = (orderModel.orderStatus ?? '').toLowerCase();
    // A BOGO order cannot be repeated — its bundles are re-priced by the offer, not by the cart.
    final bool reorderEnabled = !(orderModel.isBogo ?? false) && Get.find<SplashController>().configModel?.repeatOrderOption == 1;
    final bool canReorder = status == 'delivered' && reorderEnabled;
    final bool canTrack = _trackable.contains(status);
    final String label = canReorder
        ? 'reorder'.tr
        : canTrack
            ? 'track_order'.tr
            : 'details'.tr;
    final bool busy = canReorder && Get.find<OrderController>().reorderingOrderId == orderModel.id;

    return _CompactOrderButton(
      label: label,
      emphasized: canReorder || canTrack,
      loading: busy,
      onPressed: busy ? null : () {
        if(canReorder) {
          Get.find<OrderController>().reorder(orderModel);
        } else if(canTrack) {
          Get.toNamed(RouteHelper.getOrderTrackingRoute(orderModel.id, orderModel.deliveryAddress?.contactPersonNumber));
        } else {
          Get.toNamed(RouteHelper.getOrderDetailsRoute(orderModel.id));
        }
      },
    );
  }
}

class _CompactOrderButton extends StatelessWidget {
  final String label;
  final bool emphasized;
  final bool loading;
  final VoidCallback? onPressed;

  const _CompactOrderButton({
    required this.label,
    required this.emphasized,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final Color foreground = emphasized ? Colors.white : primary;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: emphasized ? primary : primary.withValues(alpha: 0.08),
        foregroundColor: foreground,
        disabledBackgroundColor: emphasized ? primary.withValues(alpha: 0.7) : primary.withValues(alpha: 0.08),
        disabledForegroundColor: foreground,
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        ),
      ),
      child: loading
          ? SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator.adaptive(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(foreground),
              ),
            )
          : Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: foreground),
            ),
    );
  }
}

class _ParcelOrderItemCard extends StatelessWidget {
  final OrderModel orderModel;
  final Future<bool> Function() onConfirmDelete;

  const _ParcelOrderItemCard({required this.orderModel, required this.onConfirmDelete});

  @override
  Widget build(BuildContext context) {
    final String status = (orderModel.orderStatus ?? '').toLowerCase();
    final bool canDelete = status == 'delivered' || status == 'canceled';
    final sender = orderModel.deliveryAddress;
    final receiver = orderModel.receiverDetails;
    final String time = _clockLabel(orderModel.createdAt);
    final String meta = [
      '${'parcel'.tr} #${orderModel.id ?? ''}',
      if(time.isNotEmpty) time,
    ].join(' · ');

    return _OrderListCard(
      slidableKey: ValueKey<int?>(orderModel.id),
      canDelete: canDelete,
      onDelete: () async {
        final bool ok = await onConfirmDelete();
        if(ok) Get.find<OrderController>().removeOrderFromList(orderModel.id);
      },
      onTap: () => Get.toNamed(RouteHelper.getOrderDetailsRoute(orderModel.id)),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _RoundedThumb(
              image: orderModel.parcelCategory?.imageFullUrl ?? '',
              size: 44,
              icon: Icons.local_shipping_outlined,
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                orderModel.parcelCategory?.name ?? 'parcel'.tr,
                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).disabledColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ])),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Text(
              PriceConverter.convertPrice(orderModel.orderAmount ?? 0),
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
            ),
          ]),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _ParcelAddressLine(
            icon: Icons.trip_origin,
            label: sender?.addressType,
            address: sender?.address ?? '',
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 7),
            child: Container(
              width: 1,
              height: 10,
              color: Theme.of(context).disabledColor.withAlpha(80),
            ),
          ),
          _ParcelAddressLine(
            icon: Icons.location_on_outlined,
            label: receiver?.addressType,
            address: receiver?.address ?? '',
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Row(children: [
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusCard(orderStatus: (orderModel.orderStatus ?? '').tr),
              ),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            _OrderActionButton(orderModel: orderModel),
          ]),
        ]),
      ),
    );
  }
}

// One address row of the parcel card: a leading icon, an optional bold type label
// (e.g. "Office :"), and the address. Label is hidden when the type is empty.
class _ParcelAddressLine extends StatelessWidget {
  final IconData icon;
  final String? label;
  final String address;

  const _ParcelAddressLine({required this.icon, required this.address, this.label});

  @override
  Widget build(BuildContext context) {
    final Color disabled = Theme.of(context).disabledColor;
    final bool hasLabel = label != null && label!.trim().isNotEmpty;

    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Icon(icon, size: 16, color: disabled),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Expanded(child: RichText(
        maxLines: 1, overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: robotoRegular.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          children: [
            if(hasLabel) TextSpan(
              text: '${label!.tr.toTitleCase()} · ',
              style: robotoMedium.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: disabled,
              ),
            ),
            TextSpan(text: address),
          ],
        ),
      )),
    ]);
  }
}

class _TripItemCard extends StatelessWidget {
  final TripDetailsModel trip;
  final Future<bool> Function() onConfirmDelete;
  const _TripItemCard({required this.trip, required this.onConfirmDelete});

  @override
  Widget build(BuildContext context) {
    final String status = trip.tripStatus ?? '';
    final bool isFailed = status == 'payment_failed';
    final Color statusColor = isFailed ? Colors.redAccent : Theme.of(context).primaryColor;
    final String quantityText = '${trip.quantity ?? 0} ${(trip.quantity ?? 0) > 1 ? 'vehicles'.tr : 'vehicle'.tr}';

    // Only confirmed and canceled trips can be deleted.
    final String statusLower = status.toLowerCase();
    final bool canDelete = statusLower == 'confirmed' || statusLower == 'canceled';

    return _OrderListCard(
      slidableKey: ValueKey<int?>(trip.id),
      canDelete: canDelete,
      onDelete: () async {
        final bool ok = await onConfirmDelete();
        if(ok) Get.find<TaxiOrderController>().removeTripFromList(trip.id);
      },
      onTap: () => Get.to(() => TaxiOrderDetailsScreen(tripId: trip.id!)),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(
                  '${'trip_id'.tr}: #${trip.id ?? ''}',
                  style: robotoBlack.copyWith(fontSize: Dimensions.fontSizeSmall),
                ),
                const SizedBox(width: Dimensions.paddingSizeDefault),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeSmall,
                    vertical: Dimensions.paddingSizeExtraSmall,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    color: statusColor.withValues(alpha: 0.1),
                  ),
                  child: Text(
                    status.tr.toTitleCase(),
                    style: robotoMedium.copyWith(
                      fontSize: Dimensions.fontSizeExtraSmall,
                      color: statusColor,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  quantityText,
                  style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall),
                ),
              ]),
              const SizedBox(height: Dimensions.paddingSizeSmall),
              Row(
                children: [
                  Container(
                    height: 30, width: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).cardColor, width: _avatarBorderWidth),
                    ),
                    child: ClipOval(
                      child: CustomImage(image: trip.provider?.logoFullUrl ?? '', fit: BoxFit.cover,
                        cacheWidth: ImageCacheHelper.pixels(context, 30 - (_avatarBorderWidth * 2)),
                      ),
                    ),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(
                    child: Text(
                      trip.provider?.name ?? '',
                      style: robotoRegular.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: Theme.of(context).disabledColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _CompactOrderButton(
                    label: 'details'.tr,
                    emphasized: false,
                    onPressed: () => Get.to(() => TaxiOrderDetailsScreen(tripId: trip.id!)),
                  ),
                ],
              ),
            ],
          ),
        ),
    );
  }
}

class _RideItemCard extends StatelessWidget {
  final RideDetails ride;
  final Future<bool> Function() onConfirmDelete;
  const _RideItemCard({required this.ride, required this.onConfirmDelete});

  @override
  Widget build(BuildContext context) {
    final String status = ride.currentStatus ?? '';
    final bool isCancelled = status == AppConstants.cancelled;
    final Color statusColor = isCancelled ? Colors.redAccent : Theme.of(context).primaryColor;
    final String iconAsset = status == 'pending'
        ? Images.searchImageIcon
        : ride.vehicleCategory?.type == 'car' ? Images.car : Images.bikeTop;

    // Only cancelled and completed rides can be deleted.
    final bool canDelete = status == AppConstants.cancelled || status == AppConstants.completed;

    return _OrderListCard(
      slidableKey: ValueKey<String?>(ride.id),
      canDelete: canDelete,
      onDelete: () async {
        final bool ok = await onConfirmDelete();
        if(ok) Get.find<RideController>().removeRideFromList(ride.id);
      },
      onTap: () => _navigateForRide(ride),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(
                  '${'ride_id'.tr}: #${ride.refId ?? ''}',
                  style: robotoBlack.copyWith(fontSize: Dimensions.fontSizeSmall),
                ),
                const SizedBox(width: Dimensions.paddingSizeDefault),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeSmall,
                    vertical: Dimensions.paddingSizeExtraSmall,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    color: statusColor.withValues(alpha: 0.1),
                  ),
                  child: Text(
                    status.tr.toTitleCase(),
                    style: robotoMedium.copyWith(
                      fontSize: Dimensions.fontSizeExtraSmall,
                      color: statusColor,
                    ),
                  ),
                ),
                const Spacer(),
              ]),
              const SizedBox(height: Dimensions.paddingSizeSmall),
              Row(
                children: [
                  Container(
                    height: 36, width: 36, alignment: Alignment.center,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                      child: Image.asset(iconAsset, height: 36, width: 36, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(
                    child: Text(
                      (ride.vehicleCategory?.type ?? '').tr.toTitleCase(),
                      style: robotoRegular.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: Theme.of(context).disabledColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _CompactOrderButton(
                    label: 'details'.tr,
                    emphasized: false,
                    onPressed: () => _navigateForRide(ride),
                  ),
                ],
              ),
            ],
          ),
        ),
    );
  }

  Future<void> _navigateForRide(RideDetails ride) async {
    final bool isRunning = ride.currentStatus != AppConstants.completed
        && ride.currentStatus != AppConstants.cancelled;
    if(isRunning) {
      await Get.find<RideController>().getCurrentRideStatus(fromRefresh: true);
      return;
    }
    final bool unpaid = ride.paymentStatus == 'unpaid'
        && (ride.currentStatus == AppConstants.completed || ride.currentStatus == AppConstants.cancelled);
    if(unpaid) {
      if(ride.currentStatus == AppConstants.cancelled && ride.tripStatus?.ongoing == null) {
        Get.to(() => RideOrderCompleteScreen(tripId: ride.id!, fromRideList: true));
      } else {
        Get.find<RideController>().getFinalFare(ride.id!);
        Get.to(() => RidePaymentScreen(rideId: ride.id!));
      }
    } else {
      Get.to(() => RideOrderCompleteScreen(tripId: ride.id!, fromRideList: true));
    }
  }
}


class _BookingItemCard extends StatelessWidget {
  final BookingModel bookingModel;
  final Future<bool> Function() onConfirmDelete;
  const _BookingItemCard({required this.bookingModel, required this.onConfirmDelete});

  @override
  Widget build(BuildContext context) {
    final String status = (bookingModel.bookingStatus ?? '').toLowerCase();
    final bool isHistory = status == 'completed' || status == 'canceled';
    final bool canDelete = isHistory;
    final bool showRebook = isHistory && bookingModel.canRebook == true;
    final List<String> names = bookingModel.serviceNames ?? const <String>[];
    final String servicesLabel = names.isEmpty
        ? '${bookingModel.detailsCount ?? 0} ${'services'.tr}'
        : names.length > 1 ? '${names.first} +${names.length - 1}' : names.first;

    return _OrderListCard(
      slidableKey: ValueKey<int?>(bookingModel.id),
      canDelete: canDelete,
      onDelete: () async {
        final bool ok = await onConfirmDelete();
        if(ok) Get.find<BookingController>().removeBookingFromList(bookingModel.id);
      },
      onTap: () => Get.toNamed(RouteHelper.getBookingDetailsRoute(bookingModel.id)),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BookingCardHeader(bookingModel: bookingModel),
              const SizedBox(height: Dimensions.paddingSizeSmall),
              Row(
                children: [
                  ImagePreviewWidget(image: bookingModel.provider?.logoFullUrl ?? '', extraCount: 0, imageSize: 40),
                  const SizedBox(width: Dimensions.paddingSizeSmall),

                  Expanded(child: Text(
                    servicesLabel,
                    style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )),

                  if (showRebook)
                    RebookButton(booking: bookingModel)
                  else
                    _CompactOrderButton(
                      label: 'details'.tr,
                      emphasized: false,
                      onPressed: () => Get.toNamed(RouteHelper.getBookingDetailsRoute(bookingModel.id)),
                    ),
                ],
              ),
            ],
          ),
        ),
    );
  }
}

class _BookingCardHeader extends StatelessWidget {
  final BookingModel bookingModel;
  const _BookingCardHeader({required this.bookingModel});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if(bookingModel.provider != null)
          Text(bookingModel.provider?.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
          ),
        Row(
          children: [
            Text('${'booking'.tr} #${bookingModel.displayId ?? bookingModel.id}',
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).disabledColor),
            ),
            const SizedBox(width: Dimensions.paddingSizeDefault),
            StatusCard(orderStatus: (bookingModel.statusLabel?.trim().isNotEmpty ?? false) ? bookingModel.statusLabel! : (bookingModel.bookingStatus ?? '').tr),
            const Spacer(),
            Text(
              PriceConverter.convertPrice(bookingModel.bookingAmount ?? -1),
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
            ),
          ],
        ),
      ],
    );
  }
}

class _DeleteOrderConfirmDialog extends StatelessWidget {
  final String title;
  final String subtitle;
  const _DeleteOrderConfirmDialog({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.delete,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            Text(
              title,
              textAlign: TextAlign.center,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: robotoRegular.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: Theme.of(context).disabledColor,
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Get.back(result: false),
                    style: TextButton.styleFrom(
                      backgroundColor: Theme.of(context).disabledColor.withAlpha(60),
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                      ),
                    ),
                    child: Text(
                      'no'.tr,
                      style: robotoBold.copyWith(
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeDefault),
                Expanded(
                  child: CustomButton(
                    buttonText: 'yes'.tr,
                    onPressed: () => Get.back(result: true),
                    height: 44,
                    radius: Dimensions.radiusSmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Shimmer placeholder shown while the first page is loading (data null/fetching)
// and for pagination — replaces the circular loaders so the list "fills in".
class _OrderListShimmer extends StatelessWidget {
  const _OrderListShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      duration: const Duration(seconds: 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
          child: Center(child: _OrderShimmerBlock(width: 90, height: 12)),
        ),
        ...List<Widget>.generate(6, (_) => const _OrderShimmerCard()),
      ]),
    );
  }
}

// Mirrors the layout of [_OrderItemCard] so the shimmer matches the real card.
class _OrderShimmerCard extends StatelessWidget {
  const _OrderShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault,
        0,
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeSmall,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          border: Border.all(color: context.appColors.border),
        ),
        child: const Padding(
          padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _OrderShimmerBlock(width: 44, height: 44),
              SizedBox(width: Dimensions.paddingSizeSmall),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _OrderShimmerBlock(width: 140, height: 14),
                SizedBox(height: 6),
                _OrderShimmerBlock(width: 90, height: 10),
              ])),
              SizedBox(width: Dimensions.paddingSizeSmall),
              _OrderShimmerBlock(width: 56, height: 14),
            ]),
            SizedBox(height: Dimensions.paddingSizeSmall),
            Row(children: [
              _OrderShimmerBlock(width: 42, height: 42),
              SizedBox(width: 6),
              _OrderShimmerBlock(width: 42, height: 42),
              SizedBox(width: Dimensions.paddingSizeSmall),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _OrderShimmerBlock(width: 160, height: 10),
                SizedBox(height: 6),
                _OrderShimmerBlock(width: 70, height: 10),
              ])),
            ]),
            SizedBox(height: Dimensions.paddingSizeSmall),
            Row(children: [
              _OrderShimmerBlock(width: 72, height: 22),
              Spacer(),
              _OrderShimmerBlock(width: 88, height: 36),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _OrderShimmerBlock extends StatelessWidget {
  final double width;
  final double height;
  const _OrderShimmerBlock({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color color = isDark ? Colors.white.withValues(alpha: 0.18) : const Color(0xFFE9E9E9);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
      ),
    );
  }
}

class _EmptyOrderView extends StatelessWidget {
  final String text;
  const _EmptyOrderView({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(Images.noDataFound, width: 140),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            Text(
              text,
              textAlign: TextAlign.center,
              style: robotoMedium.copyWith(
                fontSize: Dimensions.fontSizeDefault,
                color: Theme.of(context).disabledColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusCard extends StatelessWidget {
  final String orderStatus;
  const StatusCard({super.key, required this.orderStatus});

  @override
  Widget build(BuildContext context) {
    final String lower = orderStatus.toLowerCase();
    StatusBadgeColors statusColors = StatusBadgeColors.resolve(context, lower);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeSmall,
        vertical: Dimensions.paddingSizeExtraSmall,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        color: statusColors.background,
      ),
      child: Text(
        orderStatus.toTitleCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: robotoMedium.copyWith(
          fontSize: Dimensions.fontSizeExtraSmall,
          color: statusColors.text,
        ),
      ),
    );
  }
}

/// Ring drawn around the circular avatars. It insets the image, so the decode
/// target has to subtract it from both sides or we decode more than is painted.
const double _avatarBorderWidth = 2;

class ImagePreviewWidget extends StatelessWidget {
  final String? image;
  final int extraCount;
  final double imageSize;

  const ImagePreviewWidget({super.key, required this.image, required this.extraCount, this.imageSize = 30});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: extraCount > 0 ? (imageSize * 2) - 5 : imageSize,
      height: imageSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: imageSize,
            width: imageSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).cardColor, width: _avatarBorderWidth),
            ),
            child: ClipOval(child: CustomImage(image: image ?? '', fit: BoxFit.cover,
              cacheWidth: ImageCacheHelper.pixels(context, imageSize - (_avatarBorderWidth * 2)),
            )),
          ),
          if(extraCount > 0) Positioned(
            left: imageSize - 5,
            child: Container(
              height: imageSize,
              width: imageSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).cardColor,
              ),
              child: Text(
                '+$extraCount', textAlign: TextAlign.center, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestTrackOrderView extends StatefulWidget {
  const _GuestTrackOrderView();

  @override
  State<_GuestTrackOrderView> createState() => _GuestTrackOrderViewState();
}

class _GuestTrackOrderViewState extends State<_GuestTrackOrderView> {
  final TextEditingController _orderIdController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  final FocusNode _orderFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  String? _countryDialCode;

  @override
  void initState() {
    super.initState();
    final String userDialCode = Get.find<AuthController>().getUserCountryCode();
    _countryDialCode = userDialCode.isNotEmpty
        ? userDialCode
        : CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).dialCode;
  }

  @override
  void dispose() {
    _orderIdController.dispose();
    _phoneNumberController.dispose();
    _orderFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  Future<void> _onTrackPressed(OrderController controller) async {
    final String phone = _phoneNumberController.text.trim();
    final String orderId = _orderIdController.text.trim();
    final String numberWithCountryCode = (_countryDialCode ?? '') + phone;
    final PhoneValid phoneValid = await CustomValidator.isPhoneValid(numberWithCountryCode);
    final String validatedNumber = phoneValid.phone;

    if(orderId.isEmpty) {
      showCustomSnackBar('please_enter_order_id'.tr);
      return;
    }
    if(phone.isEmpty) {
      showCustomSnackBar('enter_phone_number'.tr);
      return;
    }
    if(!phoneValid.isValid) {
      showCustomSnackBar('invalid_phone_number'.tr);
      return;
    }

    final response = await controller.trackOrder(
      orderId, null, false,
      contactNumber: validatedNumber, fromGuestInput: true,
    );
    if(response != null && response.isSuccess) {
      Get.toNamed(RouteHelper.getGuestTrackOrderScreen(orderId, validatedNumber));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = ResponsiveHelper.isDesktop(context);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.radiusExtraLarge,
          vertical: Dimensions.paddingSizeLarge,
        ),
        child: Column(children: [
          CustomTextField(
            labelText: 'order_id'.tr,
            titleText: 'write_order_id'.tr,
            controller: _orderIdController,
            focusNode: _orderFocus,
            nextFocus: _phoneFocus,
            inputType: TextInputType.number,
            showTitle: isDesktop,
            required: true,
            validator: (value) => ValidateCheck.validateEmptyText(value, null),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraLarge),

          CustomTextField(
            titleText: 'enter_phone_number'.tr,
            labelText: 'phone'.tr,
            controller: _phoneNumberController,
            focusNode: _phoneFocus,
            inputType: TextInputType.phone,
            inputAction: TextInputAction.done,
            isPhone: true,
            showTitle: isDesktop,
            onCountryChanged: (CountryCode countryCode) => _countryDialCode = countryCode.dialCode,
            countryDialCode: _countryDialCode ?? Get.find<LocalizationController>().locale.countryCode,
            required: true,
            validator: (value) => ValidateCheck.validateEmptyText(value, null),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraLarge),

          GetBuilder<OrderController>(builder: (orderController) {
            return CustomButton(
              buttonText: 'track_order'.tr,
              isLoading: orderController.isLoading,
              width: isDesktop ? 300 : double.infinity,
              onPressed: () => _onTrackPressed(orderController),
            );
          }),

          // Reference link to the service-module booking tracker (guests can't otherwise track bookings).
          if (ModuleHelper.isActiveServiceModule()) ...[
            const SizedBox(height: Dimensions.paddingSizeDefault),
            TextButton(
              onPressed: () => Get.toNamed(RouteHelper.getBookingTrackRoute()),
              child: Text(
                'track_a_service_booking'.tr,
                style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
