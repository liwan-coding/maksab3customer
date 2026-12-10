import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/features/banner/controllers/banner_controller.dart';
import 'package:sixam_mart/features/order/controllers/order_controller.dart';
import 'package:sixam_mart/features/smart_banner/controllers/smart_banner_controller.dart';
import 'package:sixam_mart/features/pro/controllers/pro_controller.dart';
import 'package:sixam_mart/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart/features/store/controllers/store_controller.dart';
import 'package:sixam_mart/features/dashboard/widgets/banner_slider.dart';
import 'package:sixam_mart/features/dashboard/widgets/last_orders_section_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/search_header_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/top_picks_near_you_widget.dart';
import 'package:sixam_mart/features/home/screens/preference_screen.dart';
import 'package:sixam_mart/features/home/widgets/home_new_module_section_widget.dart';
import 'package:sixam_mart/features/home/widgets/home_smart_banner_widget.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sliver_tools/sliver_tools.dart';

class HomeNewScreen extends StatefulWidget {
  final Key searchHeaderKey;
  final ValueListenable<bool>? isSearchPinned;
  const HomeNewScreen({
    super.key,
    required this.searchHeaderKey,
    this.isSearchPinned,
  });

  @override
  State<HomeNewScreen> createState() => _HomeNewScreenState();
}

class _HomeNewScreenState extends State<HomeNewScreen> {
  final ScrollController _scrollController = ScrollController();
  Timer? _preferenceScreenTimer;
  bool _preferenceScreenShown = false;

  bool _moduleSectionExpanded = false;
  bool _dimOverlayVisible = false;
  ScrollPosition? _parentScrollPosition;

  void _schedulePreferenceScreen() {
    final int delayInSeconds = 3 + Random().nextInt(5);
    _preferenceScreenTimer = Timer(Duration(seconds: delayInSeconds), () {
      if (!mounted ||
          _preferenceScreenShown ||
          !(ModalRoute.of(context)?.isCurrent ?? false)) {
        return;
      }
      _preferenceScreenShown = true;
      Get.to(
        () => const PreferenceScreen(),
        transition: Transition.rightToLeft,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<OrderController>().getLastOrders(isHome: false);
      Get.find<StoreController>().getFeaturedStoreList(fromHome: true);
      if (Get.find<ProfileController>().userInfoModel?.proStatus ?? false) {
        Get.find<ProController>().getProActiveOffer(moduleType: 'grocery');
      }
    });
    Get.find<SmartBannerController>().getSmartBanners(notify: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ScrollableState? scrollable = Scrollable.maybeOf(context);
    final ScrollPosition? newPosition = scrollable?.position;
    if (newPosition != _parentScrollPosition) {
      _parentScrollPosition?.removeListener(_handleParentScroll);
      _parentScrollPosition = newPosition;
      _parentScrollPosition?.addListener(_handleParentScroll);
    }
  }

  void _handleParentScroll() {
    if (_dimOverlayVisible) {
      _hideDimOverlay();
    }
  }

  void _setModuleExpanded(bool expanded) {
    if (_moduleSectionExpanded == expanded) {
      return;
    }
    setState(() {
      _moduleSectionExpanded = expanded;
      _dimOverlayVisible = expanded;
    });
  }

  void _hideDimOverlay() {
    if (!_dimOverlayVisible) {
      return;
    }
    setState(() {
      _dimOverlayVisible = false;
    });
  }

  @override
  void dispose() {
    _parentScrollPosition?.removeListener(_handleParentScroll);
    _parentScrollPosition = null;
    _preferenceScreenTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool desktop = ResponsiveHelper.isDesktop(context);
    // The floating nav pill is 62 tall and sits 15 above the scaffold edge.
    // Android already insets that edge; iOS does not.
    final double bottomClearance = desktop
        ? Dimensions.paddingSizeExtraLarge
        : 62 +
              Dimensions.paddingSizeDefault +
              Dimensions.paddingSizeLarge +
              (GetPlatform.isAndroid
                  ? 0.0
                  : MediaQuery.viewPaddingOf(context).bottom);

    return MultiSliver(
      children: [
        /// Main Content
        SliverToBoxAdapter(
          child: Center(
            child: Container(
              width: Dimensions.webMaxWidth,
              color: Theme.of(context).cardColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(Dimensions.radiusExtraLarge),
                    ),
                    child: InFeedSearchHeader(
                      pinned: widget.isSearchPinned,
                      child: SearchAndQuickFilterWidget(
                        key: widget.searchHeaderKey,
                        isPinned: false,
                        showQuickFilters: false,
                        isHomeModule: true,
                      ),
                    ),
                  ),

                  HomeNewModuleSectionWidget(
                    isExpanded: _moduleSectionExpanded,
                    onExpandedChanged: _setModuleExpanded,
                  ),

                  _DimmableSection(
                    isDimmed: _dimOverlayVisible,
                    onDismiss: _hideDimOverlay,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const HomeSmartBannerWidget(),

                        const LastOrdersSectionWidget(),

                        _HomeDiscoveryFeed(bottomClearance: bottomClearance),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Banners and featured stores. Hidden once both have loaded empty, so the
/// home does not keep a blank white panel under the services.
class _HomeDiscoveryFeed extends StatelessWidget {
  final double bottomClearance;
  const _HomeDiscoveryFeed({required this.bottomClearance});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BannerController>(
      builder: (bannerController) {
        return GetBuilder<StoreController>(
          builder: (storeController) {
            final images = bannerController.featuredBannerList;
            final stores = storeController.featuredStoreList;
            final bool showBanners = images == null || images.isNotEmpty;
            final bool showStores = stores == null || stores.isNotEmpty;

            if (!showBanners && !showStores) {
              return SizedBox(height: bottomClearance);
            }

            return Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: Column(
                children: [
                  if (showBanners) ...[
                    const SizedBox(height: Dimensions.paddingSizeLarge),
                    const BannerSliderWidget(isFeatured: true),
                  ],
                  if (showStores) ...[
                    const SizedBox(height: Dimensions.paddingSizeExtraLarge),
                    TopPicksNearYouWidget(
                      title: 'featured_stores_restaurants'.tr,
                      isFeatured: true,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DimmableSection extends StatelessWidget {
  final bool isDimmed;
  final VoidCallback onDismiss;
  final Widget child;

  const _DimmableSection({
    required this.isDimmed,
    required this.onDismiss,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -Dimensions.radiusExtraLarge,
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            ignoring: !isDimmed,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: AnimatedOpacity(
                opacity: isDimmed ? 1.0 : 0.0,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: const ClipPath(
                  clipper: _DimYokeClipper(
                    cornerRadius: Dimensions.radiusExtraLarge,
                  ),
                  child: ColoredBox(color: Color(0x66000000)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DimYokeClipper extends CustomClipper<Path> {
  final double cornerRadius;

  const _DimYokeClipper({required this.cornerRadius});

  @override
  Path getClip(Size size) {
    final double r = cornerRadius;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..arcToPoint(
        Offset(size.width - r, r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(r, r)
      ..arcToPoint(
        const Offset(0, 0),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _DimYokeClipper oldClipper) =>
      cornerRadius != oldClipper.cornerRadius;
}
