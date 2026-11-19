import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/widgets/lazy_sliver.dart';
import 'package:sixam_mart/common/widgets/title_widget.dart';
import 'package:sixam_mart/features/banner/controllers/banner_controller.dart';
import 'package:sixam_mart/features/bogo_offer/controllers/bogo_offer_controller.dart';
import 'package:sixam_mart/features/bundle/controllers/bundle_controller.dart';
import 'package:sixam_mart/features/bundle/widgets/bundle_section_widget.dart';
import 'package:sixam_mart/features/category/controllers/category_controller.dart';
import 'package:sixam_mart/features/dashboard/modules/shop/widgets/shop_upto_offer.dart';
import 'package:sixam_mart/features/dashboard/widgets/banner_slider.dart';
import 'package:sixam_mart/features/dashboard/widgets/bogo_offer_card_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/category_section.dart';
import 'package:sixam_mart/features/dashboard/widgets/explore_restaurant_section.dart';
import 'package:sixam_mart/features/dashboard/widgets/featured_restaurant.dart';
import 'package:sixam_mart/features/dashboard/widgets/items_you_will_love_section.dart';
import 'package:sixam_mart/features/dashboard/widgets/just_for_you_section.dart';
import 'package:sixam_mart/features/dashboard/widgets/last_orders_section_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/last_visited_store_section.dart';
import 'package:sixam_mart/features/dashboard/widgets/search_header_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/sliver_gap.dart';
import 'package:sixam_mart/features/dashboard/widgets/top_picks_near_you_widget.dart';
import 'package:sixam_mart/features/dashboard/widgets/trending_dishes_section.dart';
import 'package:sixam_mart/features/home/controllers/advertisement_controller.dart';
import 'package:sixam_mart/features/home/controllers/home_controller.dart';
import 'package:sixam_mart/features/home/widgets/views/promotional_banner_view.dart';
import 'package:sixam_mart/features/item/controllers/campaign_controller.dart';
import 'package:sixam_mart/features/item/controllers/item_controller.dart';
import 'package:sixam_mart/features/order/controllers/order_controller.dart';
import 'package:sixam_mart/features/reels/controllers/reels_controller.dart';
import 'package:sixam_mart/features/reels/widgets/reels_section_widget.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/features/store/controllers/store_controller.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/module_helper.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sliver_tools/sliver_tools.dart';

class FoodModuleScreen extends StatefulWidget {
  final Key searchHeaderKey;
  final Key exploreRestaurantKey;
  final ScrollController scrollController;
  final ValueListenable<bool>? isSearchPinned;
  const FoodModuleScreen({super.key, required this.searchHeaderKey, required this.exploreRestaurantKey, required this.scrollController, this.isSearchPinned});

  @override
  State<FoodModuleScreen> createState() => _FoodModuleScreenState();
}

class _FoodModuleScreenState extends State<FoodModuleScreen> {

  @override
  Widget build(BuildContext context) {
    return MultiSliver(children: [
      // Section: search and quick filters
      SliverToBoxAdapter(
        child: InFeedSearchHeader(
          pinned: widget.isSearchPinned,
          child: SearchAndQuickFilterWidget(key: widget.searchHeaderKey, isPinned: false),
        ),
      ),

      // Find Your Food section — title + category collapse together when empty
      GetBuilder<CategoryController>(builder: (controller) {
        final visible = controller.categoryList == null || controller.categoryList!.isNotEmpty;
        return _conditionalSection(visible: visible, slivers: [
          sliverGepY(value: Dimensions.paddingSizeExtraSmall),
          sliverPadX(child: TitleWidget(title: 'find_your_food'.tr)),
          sliverGepY(value: Dimensions.paddingSizeDefault),
          const SliverToBoxAdapter(child: CategorySection(asList: true)),
          sliverGepY(value: Dimensions.paddingSizeLarge),
        ]);
      }),

      // banner
      GetBuilder<BannerController>(builder: (controller) {
        final visible = controller.bannerImageList == null || controller.bannerImageList!.isNotEmpty;
        return _conditionalSection(visible: visible, slivers: [
          const SliverToBoxAdapter(child: BannerSliderWidget()),
          sliverGepY(value: Dimensions.paddingSizeDefault),
        ]);
      }),

      // top offer promo card — has no loading shimmer, so show only when a valid offer exists
      GetBuilder<HomeController>(builder: (controller) {
        final topOffer = controller.topOffer;
        final visible = topOffer != null && topOffer.discount != null && topOffer.discount! > 0;
        return _conditionalSection(visible: visible, slivers: [
          sliverPadX(child: const ShopUpToOffer(variant: TopOfferVariant.food)),
          sliverGepY(value: Dimensions.paddingSizeDefault),
        ]);
      }),

      // Section: featured stores list
      LazySliver(
        onReveal: () => Get.find<AdvertisementController>().getAdvertisementList(),
        sliver: GetBuilder<AdvertisementController>(builder: (controller) {
          final visible = controller.advertisementList == null || controller.advertisementList!.isNotEmpty;
          return _conditionalSection(visible: visible, slivers: [
            sliverPadX(child: const FeaturedRestaurant()),
            sliverGepY(value: Dimensions.paddingSizeDefault),
          ]);
        }),
      ),

      // reels
      LazySliver(
        onReveal: () => Get.find<ReelsController>().getReelsList(offset: 1),
        sliver: GetBuilder<ReelsController>(builder: (controller) {
          final visible = (controller.reelsList == null && controller.isLoading)
              || (controller.reelsList != null && controller.reelsList!.isNotEmpty);
          return _conditionalSection(visible: visible, slivers: [
            const SliverToBoxAdapter(child: ReelsSectionWidget()),
            sliverGepY(value: Dimensions.paddingSizeDefault),
          ]);
        }),
      ),

      // Section: BOGO offers — the whole block hides itself when no offer is live
      LazySliver(
        onReveal: () => Get.find<BogoOfferController>().getBogoHomeData(),
        sliver: GetBuilder<BogoOfferController>(builder: (controller) {
          return _conditionalSection(visible: controller.showHomeCard, slivers: [
            const SliverToBoxAdapter(child: BogoOfferCardWidget()),
            sliverGepY(value: Dimensions.paddingSizeDefault),
          ]);
        }),
      ),

      // Section: Recommended For You
      LazySliver(
        onReveal: () => Get.find<StoreController>().getRecommendedStoreList(),
        sliver: GetBuilder<StoreController>(
          // Only this section's visibility; its content has its own builders.
          filter: (controller) => controller.recommendedStoreList == null || controller.recommendedStoreList!.isNotEmpty,
          builder: (controller) {
          final visible = controller.recommendedStoreList == null || controller.recommendedStoreList!.isNotEmpty;
          return _conditionalSection(visible: visible, slivers: [
            SliverToBoxAdapter(
              child: TopPicksNearYouWidget(title: "recommended_for_you".tr, isRecommended: true,),
            ),
          ]);
        }),
      ),

      // Section: just for you (self-collapses when there are no campaigns)
      LazySliver(
        onReveal: () {
          Get.find<CampaignController>().getBasicCampaignList(true);
          Get.find<CampaignController>().getItemCampaignList(true);
        },
        sliver: const SliverToBoxAdapter(child: JustForYouSection()),
      ),
      sliverGepY(value: Dimensions.paddingSizeLarge),

      // Section: bundle items — the block hides itself when the module has no
      // bundles, which is also what the endpoint returns when the feature is off.
      LazySliver(
        onReveal: () {
          if(ModuleHelper.isBundleEnabled(moduleType: AppConstants.food)) {
            Get.find<BundleController>().getBundleHome();
          }
        },
        sliver: GetBuilder<BundleController>(builder: (controller) {
          return _conditionalSection(visible: controller.homeBundles?.isNotEmpty ?? false, slivers: [
            const SliverToBoxAdapter(child: BundleSectionWidget()),
          ]);
        }),
      ),

      // Section: quick Delivery
      LazySliver(
        onReveal: () => Get.find<StoreController>().getLatestStoreList(true, 'all', false),
        sliver: GetBuilder<StoreController>(
          // Only this section's visibility; its content has its own builders.
          filter: (controller) => controller.latestStoreList == null || controller.latestStoreList!.isNotEmpty,
          builder: (controller) {
          final visible = controller.latestStoreList == null || controller.latestStoreList!.isNotEmpty;
          return _conditionalSection(visible: visible, slivers: [
            SliverToBoxAdapter(
              child: TopPicksNearYouWidget(isQuick: true, height: 85, title: "quick_delivery".tr, subTitle: 'get_fastest_order_from_your_nearby_restaurant'.tr,),
            ),
            // sliverGepY(value: Dimensions.paddingSizeDefault),
          ]);
        }),
      ),

      // Section: last orders (self-collapses; no trailing gap)
      LazySliver(
        onReveal: () {
          if(AuthHelper.isLoggedIn() && Get.find<SplashController>().configModel?.repeatOrderOption == 1) {
            Get.find<OrderController>().getLastOrders(isHome: false);
          }
        },
        sliver: const SliverToBoxAdapter(child: LastOrdersSectionWidget(moduleType: AppConstants.food, showTitleFirst : true)),
      ),

      // Section: last visited store (self-collapses when there is nothing to show)
      LazySliver(
        onReveal: () {
          if(AuthHelper.isLoggedIn() && Get.find<SplashController>().configModel?.repeatOrderOption == 1) {
            Get.find<StoreController>().getVisitAgainStoreList(fromModule: true);
          }
        },
        sliver: const SliverToBoxAdapter(child: LastVisitedStoreSection()),
      ),
      sliverGepY(value: Dimensions.paddingSizeDefault),

      // Section: top picks carousel — divider + gap collapse with it
      LazySliver(
        onReveal: () => Get.find<StoreController>().getTopOfferStoreList(true, false),
        sliver: GetBuilder<StoreController>(
          // Only this section's visibility; its content has its own builders.
          filter: (controller) => controller.topOfferStoreList == null || controller.topOfferStoreList!.isNotEmpty,
          builder: (controller) {
          final visible = controller.topOfferStoreList == null || controller.topOfferStoreList!.isNotEmpty;
          return _conditionalSection(visible: visible, slivers: [
            SliverToBoxAdapter(
              child: TopPicksNearYouWidget(title: "top_picks_near_you".tr, isNearYou: true),
            ),
            SliverToBoxAdapter(child: Container(
              height: 5, width: double.infinity, color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
            )),
            sliverGepY(value: Dimensions.paddingSizeDefault),
          ]);
        }),
      ),

      // Section: trending dishes
      LazySliver(
        onReveal: () => Get.find<ItemController>().getDiscountedItemList(offset: '1', firstTimeCategoryLoad: true),
        sliver: GetBuilder<ItemController>(
          // Only this section's visibility; its content has its own builders.
          filter: (controller) => controller.discountedItemList == null || controller.discountedItemList!.isNotEmpty,
          builder: (controller) {
          final visible = controller.discountedItemList == null || controller.discountedItemList!.isNotEmpty;
          return _conditionalSection(visible: visible, slivers: [
            SliverToBoxAdapter(child: TrendingDishesSectionWidget(title: "trending_dishes".tr)),
            sliverGepY(value: Dimensions.paddingSizeDefault),
          ]);
        }),
      ),

      // Section: items you will love
      LazySliver(
        onReveal: () => Get.find<ItemController>().getPopularItemList(offset: '1', firstTimeCategoryLoad: true),
        sliver: GetBuilder<ItemController>(
          // Only this section's visibility; its content has its own builders.
          filter: (controller) => controller.popularItemList == null || controller.popularItemList!.isNotEmpty,
          builder: (controller) {
          final visible = controller.popularItemList == null || controller.popularItemList!.isNotEmpty;
          return _conditionalSection(visible: visible, slivers: [
            SliverToBoxAdapter(child: ItemsYouWillLoveSectionWidget(title: 'items_you_will_love'.tr,)),
            sliverGepY(value: Dimensions.paddingSizeSmall),
          ]);
        }),
      ),

      // Section: promotional banner
      LazySliver(
        onReveal: () => Get.find<BannerController>().getPromotionalBannerList(true),
        sliver: const PromotionalBannerSliver(),
      ),
      sliverGepY(value: Dimensions.paddingSizeDefault),

      SliverToBoxAdapter(child: Container(
        height: 5, width: double.infinity, color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
      )),
      sliverGepY(value: Dimensions.paddingSizeDefault),

      // Section: explore restaurants
      LazySliver(
        onReveal: () => Get.find<StoreController>().getStoreList(1, true),
        sliver: ExploreRestaurantSection(exploreRestaurantKey: widget.exploreRestaurantKey, scrollController: widget.scrollController,),
      ),

    ]
    );
  }
}

Widget _conditionalSection({required bool visible, required List<Widget> slivers}) {
  return visible
      ? MultiSliver(children: slivers)
      : const SliverToBoxAdapter(child: SizedBox.shrink());
}
