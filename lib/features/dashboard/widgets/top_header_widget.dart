import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/widgets/cart_widget.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/features/location/controllers/location_controller.dart';
import 'package:sixam_mart/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart/features/cart/screens/global_cart_screen.dart';
import 'package:sixam_mart/features/rental_module/common/widgets/rant_cart_widget.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/address_helper.dart';
import 'package:sixam_mart/helper/module_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

class TopHeaderWidget extends StatelessWidget {
  final bool isHomeModule;
  final bool isParcelModule;
  final String? title;
  final VoidCallback? onBackTap;
  final bool showModuleTabs;

  const TopHeaderWidget({
    super.key,
    required this.isHomeModule,
    this.isParcelModule = false,
    this.title,
    this.onBackTap,
    this.showModuleTabs = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.appColors.headerTint,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DashboardAppBar(isHomeModule: isHomeModule, isParcelModule: isParcelModule, title: title, onBackTap: onBackTap),
          if(showModuleTabs) const ModuleTabs(),
        ],
      ),
    );
  }
}

class DashboardAppBar extends StatelessWidget {
  final bool isHomeModule;
  final bool isParcelModule;
  final String? title;
  final VoidCallback? onBackTap;

  const DashboardAppBar({
    super.key,
    required this.isHomeModule,
    this.isParcelModule = false,
    this.title,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    // final bool showBackButton = onBackTap != null || !isHomeModule;
    final String? moduleType = Get.find<SplashController>().module?.moduleType?.toString();
    final bool isRentalModule = moduleType == AppConstants.taxi;
    // Rental uses its own cart (RantCartWidget) instead of the global CartWidget.
    final bool showCart = !isParcelModule && moduleType != AppConstants.ride && !isRentalModule;
    return Center(
      child: SizedBox(
        width: Dimensions.webMaxWidth,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeSmall,
            vertical: Dimensions.paddingSizeDefault,
          ),
          child: Row(
            children: [
              // if(showBackButton) ...[
              //   _BackButtonWidget(onTap: onBackTap ?? () => Get.find<SplashController>().selectModuleIndex(0)),
              //   const SizedBox(width: Dimensions.paddingSizeDefault),
              // ],

              Expanded(
                child: title != null
                    ? Text(
                        title!,
                        style: robotoBold.copyWith(
                          fontSize: Dimensions.fontSizeLarge,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      )
                    : GetBuilder<LocationController>(builder: (locationController) {
                  final String addressText = AddressHelper.getUserAddressFromSharedPref()?.address?.trim().isNotEmpty ?? false
                      ? AddressHelper.getUserAddressFromSharedPref()!.address!
                      : 'select_your_location'.tr;

                  return InkWell(
                    // borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusDefault)),
                    onTap: () => locationController.navigateToLocationScreen('home'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.placemark_fill,
                              size: Dimensions.fontSizeSmall,
                              color: Theme.of(context).primaryColor,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              (isParcelModule || moduleType == AppConstants.ride ? 'pickup_at'.tr : 'deliver_to'.tr).toUpperCase(),
                              style: robotoBold.copyWith(
                                fontSize: Dimensions.fontSizeExtraSmall,
                                color: Theme.of(context).primaryColor,
                                letterSpacing: 0.8,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),

                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                addressText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: robotoBold.copyWith(
                                  fontSize: Dimensions.fontSizeLarge,
                                  color: Theme.of(context).textTheme.bodyLarge?.color,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: Dimensions.fontSizeExtraLarge,
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                            ),
                            const SizedBox(width: Dimensions.paddingSizeLarge),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ),

              const SizedBox(width: Dimensions.paddingSizeSmall),

              _HeaderActionButton(
                onTap: () => Get.toNamed(RouteHelper.getNotificationRoute()),
                child: GetBuilder<NotificationController>(builder: (notificationController) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Image.asset(Images.bellOn, height: 20, width: 20, color: Theme.of(context).textTheme.bodyLarge!.color),

                      if(notificationController.hasNotification)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          height: 9,
                          width: 9,
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(width: 1, color: Theme.of(context).cardColor),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              if(showCart)
                _HeaderActionButton(
                  onTap: () => Get.to(() => const GlobalCartScreen(fromNav: false)),
                  child: const CartWidget(size: 20),
                ),

              if(isRentalModule)
                RantCartWidget(callback: (_) {}),
            ],
          ),
        ),
      ),
    );
  }
}

// class _BackButtonWidget extends StatelessWidget {
//   final VoidCallback onTap;
//   const _BackButtonWidget({required this.onTap});

//   @override
//   Widget build(BuildContext context) {
//     return InkWell(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
//         decoration: BoxDecoration(
//           shape: BoxShape.circle,
//           color: Theme.of(context).cardColor,
//           boxShadow: lightShadow,
//         ),
//         alignment: Alignment.center,
//         child: Icon(
//           Icons.arrow_back_ios_new_rounded,
//           size: 20, color: Theme.of(context).textTheme.bodyLarge?.color,
//         ),
//       ),
//     );
//   }
// }

class _HeaderActionButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  const _HeaderActionButton({
    required this.child,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      shape: const CircleBorder(),
      elevation: 0,
      shadowColor: Theme.of(context).shadowColor,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(width: 40, height: 40, child: Center(child: child)),
      ),
    );
  }
}

class ModuleTabs extends StatelessWidget {
  const ModuleTabs({super.key});

  static const double textTabHeight = 34;
  static const double iconTabHeight = 66;
  /// Same slot for every module, so a long name cannot widen its tab.
  static const double iconTabWidth = 76;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SplashController>(builder: (splashController) {
      if(splashController.moduleList == null) {
        return const _ModuleTabsShimmer();
      }

      final List<_FoodModuleModuleTabData> tabs = _buildTabs(splashController);
      final int selectedIndex = splashController.selectedModuleIndex >= tabs.length ? 0 : splashController.selectedModuleIndex;
      // Icons only when the admin has uploaded at least one; otherwise the
      // tabs stay text-only rather than showing a row of generic glyphs.
      final bool showIcons = tabs.any((tab) => tab.iconUrl?.isNotEmpty ?? false);
      final double fontSize = showIcons ? Dimensions.fontSizeSmall : Dimensions.fontSizeDefault;

      return DefaultTabController(
        key: ValueKey('food-module-module-tab-$selectedIndex-${tabs.length}'),
        length: tabs.length,
        initialIndex: selectedIndex,
        child: Center(
          child: SizedBox(
            height: showIcons ? ModuleTabs.iconTabHeight : ModuleTabs.textTabHeight,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
              labelPadding: EdgeInsets.symmetric(horizontal: showIcons ? 0 : Dimensions.paddingSizeDefault),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              splashFactory: NoSplash.splashFactory,
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              indicator: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusLarge)),
              ),
              labelStyle: robotoBold.copyWith(
                fontSize: fontSize,
                color: Theme.of(context).textTheme.bodyLarge!.color,
              ),
              unselectedLabelStyle: robotoBold.copyWith(
                fontSize: fontSize,
              ),
              labelColor: Theme.of(context).textTheme.bodyLarge?.color,
              unselectedLabelColor: Theme.of(context).disabledColor,
              onTap: (index) => tabs[index].onTap?.call(),
              tabs: tabs.map((tab) {
                if(!showIcons) return Tab(text: tab.label);
                return SizedBox(
                  width: ModuleTabs.iconTabWidth,
                  height: ModuleTabs.iconTabHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ModuleTabIcon(iconUrl: tab.iconUrl, isHome: tab.isHome),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          tab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      );
    });
  }

  List<_FoodModuleModuleTabData> _buildTabs(SplashController splashController) {
    final List<_FoodModuleModuleTabData> tabs = [
      _FoodModuleModuleTabData(
        label: 'home'.tr,
        isHome: true,
        isSelected: splashController.selectedModuleIndex == 0,
        onTap: () => splashController.selectHomeModule(),
      ),
    ];

    int selectedIndex = 1;
    if(splashController.moduleList != null && splashController.moduleList!.isNotEmpty) {
      for(int index = 0; index < splashController.moduleList!.length; index++) {
        final module = splashController.moduleList![index];
        final String moduleType = module.moduleType?.toString() ?? '';
        final int currentTabIndex = selectedIndex;

        tabs.add(
          _FoodModuleModuleTabData(
            label: ModuleHelper.moduleDisplayName(moduleType, moduleName: module.moduleName),
            iconUrl: module.iconFullUrl,
            isSelected: splashController.selectedModuleIndex == currentTabIndex,
            onTap: () => splashController.selectModuleByTabIndex(currentTabIndex),
          ),
        );
        selectedIndex++;
      }
    }

    if(tabs.length == 1) {
      tabs.addAll([
        _FoodModuleModuleTabData(
          label: 'Food',
          isSelected: splashController.selectedModuleIndex == 1,
          onTap: () => splashController.selectModuleIndex(1),
        ),
        _FoodModuleModuleTabData(
          label: 'Grocery',
          isSelected: splashController.selectedModuleIndex == 2,
          onTap: () => splashController.selectModuleIndex(2),
        ),
        _FoodModuleModuleTabData(
          label: 'Shop',
          isSelected: splashController.selectedModuleIndex == 3,
          onTap: () => splashController.selectModuleIndex(3),
        ),
        _FoodModuleModuleTabData(
          label: 'Pharmacy',
          isSelected: splashController.selectedModuleIndex == 4,
          onTap: () => splashController.selectModuleIndex(4),
        ),
      ]);
    }

    return tabs;
  }
}

class _FoodModuleModuleTabData {
  final String label;
  final String? iconUrl;
  final bool isHome;
  final bool isSelected;
  final VoidCallback? onTap;

  const _FoodModuleModuleTabData({
    required this.label,
    this.iconUrl,
    this.isHome = false,
    this.isSelected = false,
    this.onTap,
  });
}

/// The tile above each module tab's name: the module's uploaded icon, a house
/// for Home, or a neutral store glyph when a module has no icon.
class _ModuleTabIcon extends StatelessWidget {
  final String? iconUrl;
  final bool isHome;

  const _ModuleTabIcon({this.iconUrl, this.isHome = false});

  static const double size = 30;

  @override
  Widget build(BuildContext context) {
    final bool hasImage = !isHome && (iconUrl?.isNotEmpty ?? false);
    final BorderRadius radius = BorderRadius.circular(Dimensions.radiusSmall);
    return Container(
      height: size,
      width: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.10),
        borderRadius: radius,
      ),
      child: hasImage
          ? CustomImage(
              image: iconUrl!,
              height: size,
              width: size,
              fit: BoxFit.cover,
            )
          : Icon(
              isHome ? Icons.home_rounded : Icons.storefront_rounded,
              size: 20,
              color: Theme.of(context).primaryColor,
            ),
    );
  }
}

/// Shown until `SplashController.moduleList` arrives. Drawn at the icon-tab
/// height, the common case, so the header does not jump when icons load.
class _ModuleTabsShimmer extends StatelessWidget {
  const _ModuleTabsShimmer();

  static const int _placeholderCount = 4;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        height: ModuleTabs.iconTabHeight,
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
          children: [
            const _HomeTabPlaceholder(),
            Shimmer(
              duration: const Duration(seconds: 2),
              child: Row(
                children: List<Widget>.generate(_placeholderCount, (_) => const _ModuleTabPlaceholder()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "Home" tab is always available (it never depends on `SplashController.moduleList`
/// loading), so it renders as real, static content — mirroring the selected-tab indicator
/// card (`indicatorSize: TabBarIndicatorSize.tab`) — instead of shimmering.
class _HomeTabPlaceholder extends StatelessWidget {
  const _HomeTabPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ModuleTabs.iconTabWidth,
      height: ModuleTabs.iconTabHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusLarge)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _ModuleTabIcon(isHome: true),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'home'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: robotoBold.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mirrors a single unselected icon tab inside the real [TabBar].
class _ModuleTabPlaceholder extends StatelessWidget {
  const _ModuleTabPlaceholder();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ModuleTabs.iconTabWidth,
      height: ModuleTabs.iconTabHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: _ModuleTabIcon.size, width: _ModuleTabIcon.size,
            decoration: BoxDecoration(color: _shimmerColor(context), borderRadius: BorderRadius.circular(Dimensions.radiusMedium)),
          ),
          const SizedBox(height: 6),
          const _Bar(width: 40, height: 10),
        ],
      ),
    );
  }
}

/// Pill-shaped placeholder for a single tab label.
class _Bar extends StatelessWidget {
  final double width;
  final double height;

  const _Bar({required this.width, this.height = 12});

  @override
  Widget build(BuildContext context) {
    return Container(height: height, width: width,
      decoration: BoxDecoration(color: _shimmerColor(context), borderRadius: BorderRadius.circular(99)),
    );
  }
}

Color _shimmerColor(BuildContext context) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? Colors.white.withValues(alpha: 0.18) : const Color(0xFFE9E9E9);
}
