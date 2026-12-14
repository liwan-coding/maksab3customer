import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart/features/cart/controllers/cart_controller.dart';
import 'package:sixam_mart/features/favourite/controllers/favourite_controller.dart';
import 'package:sixam_mart/features/home/controllers/home_controller.dart';
import 'package:sixam_mart/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart/features/profile/widgets/logout_confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart/features/rental_module/rental_cart_screen/controllers/taxi_cart_controller.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class ProfileLogoutButtonWidget extends StatelessWidget {
  const ProfileLogoutButtonWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // Hidden for guests: sign-in lives in the header. ProfileController.update()
    // on logout rebuilds this and removes the button once the token is cleared.
    return GetBuilder<ProfileController>(builder: (_) {
      if (!AuthHelper.isLoggedIn()) return const SizedBox.shrink();

      final AppColors colors = context.appColors;
      final Color actionColor = Theme.of(context).colorScheme.error;

      return Padding(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.paddingSizeDefault,
          Dimensions.paddingSizeExtraLarge,
          Dimensions.paddingSizeDefault,
          0,
        ),
        child: Material(
          color: colors.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
            side: BorderSide(color: colors.border),
          ),
          child: InkWell(
            onTap: () => _confirmLogout(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout_rounded, size: 20, color: actionColor),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                    Flexible(
                      child: Text(
                        'logout'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: actionColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  void _confirmLogout(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (con) => LogoutConfirmationBottomSheetWidget(
        onYesPressed: () async {
          Get.find<AuthController>().resetOtpView();
          Get.find<ProfileController>().clearUserInfo();
          Get.find<AuthController>().socialLogout();
          Get.find<CartController>().clearCartList();
          Get.find<FavouriteController>().removeFavourite();
          await Get.find<AuthController>().clearSharedData();
          Get.find<HomeController>().forcefullyNullCashBackOffers();
          if (Get.find<SplashController>().module != null) {
            Get.find<TaxiCartController>().getCarCartList();
          }
          Get.find<ProfileController>().update();
          Get.back();
          showCustomSnackBar('logout_successful'.tr, isError: false);
        },
      ),
    );
  }
}
