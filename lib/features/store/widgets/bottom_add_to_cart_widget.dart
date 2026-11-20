import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';
import 'package:sixam_mart/features/cart/controllers/cart_controller.dart';
import 'package:sixam_mart/features/cart/domain/models/all_carts_model.dart';
import 'package:sixam_mart/features/cart/screens/cart_screen.dart';
import 'package:sixam_mart/features/cart/screens/global_cart_screen.dart';

class BottomAddToCartWidget extends StatelessWidget {
  final int? storeId;
  const BottomAddToCartWidget({super.key, this.storeId});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<CartController>(builder: (cartController) {
      final bool isStoreSpecific = storeId != null;
      final AllCartsModel? existingGroup = isStoreSpecific ? cartController.getCartsForStore(storeId!) : null;

      // localCartsOfGroup folds a bundle into one row; group.carts and store.itemCount
      // both come from get-all, which still counts every member separately.
      final int itemCount = (isStoreSpecific && existingGroup != null)
          ? cartController.localCartsOfGroup(existingGroup).length
          : cartController.cartList.length;

      final Color onPrimary = Theme.of(context).colorScheme.onPrimary;
      final TextStyle labelStyle = robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: onPrimary);

      // The outer box keeps its height: StoreScreen measures it to pad the end of the list.
      return Center(
        child: SizedBox(
          height: GetPlatform.isIOS ? 100 : 70, width: Get.width,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: Material(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                child: InkWell(
                  borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                  onTap: () {
                    if (isStoreSpecific) {
                      CartScreen.openAsBottomSheet(context, storeId: storeId!);
                    } else {
                      Get.to(() => const GlobalCartScreen(fromNav: false));
                    }
                  },
                  child: SizedBox(
                    height: 50,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                      child: Row(children: [
                        Text('$itemCount ${(itemCount == 1 ? 'item' : 'items').tr}', style: labelStyle),
                        const Spacer(),
                        Text('view_cart'.tr, style: labelStyle),
                        Icon(Icons.chevron_right_rounded, color: onPrimary, size: 22),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
