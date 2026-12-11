import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/features/order/screens/my_order_screen.dart';
import 'package:sixam_mart/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/price_converter.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class ProfileStatCardsWidget extends StatelessWidget {
  const ProfileStatCardsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProfileController>(builder: (profileController) {
      final bool isLoggedIn = AuthHelper.isLoggedIn();
      if (!isLoggedIn || profileController.userInfoModel == null) {
        return const SizedBox.shrink();
      }

      final user = profileController.userInfoModel!;
      final config = Get.find<SplashController>().configModel!;
      final List<_StatItemData> items = [
        if (config.loyaltyPointStatus == 1) _StatItemData(
          value: (user.loyaltyPoint ?? 0).toString(),
          labelKey: 'loyalty_point',
          onTap: () => Get.toNamed(RouteHelper.getLoyaltyRoute()),
        ),
        if (config.customerWalletStatus == 1) _StatItemData(
          value: PriceConverter.convertPrice(user.walletBalance, forMenuWallet: true),
          labelKey: 'wallet',
          onTap: () => Get.toNamed(RouteHelper.getWalletRoute()),
          showAction: false,
        ),
        _StatItemData(
          value: (user.orderCount ?? 0).toString(),
          labelKey: 'order',
          onTap: () => Get.to(() => const MyOrderScreen()),
          showAction: false,
        ),
      ];

      final AppColors colors = context.appColors;

      return Padding(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.paddingSizeDefault,
          Dimensions.paddingSizeDefault,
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
          child: Row(
            children: [
              for (int index = 0; index < items.length; index++) ...[
                if (index > 0) Container(width: 1, height: 28, color: colors.border),
                Expanded(child: _StatCell(data: items[index])),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _StatItemData {
  final String value;
  final String labelKey;
  final VoidCallback onTap;
  final bool showAction;

  const _StatItemData({
    required this.value,
    required this.labelKey,
    required this.onTap,
    this.showAction = true,
  });
}

class _StatCell extends StatelessWidget {
  final _StatItemData data;
  const _StatCell({required this.data});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final String label = data.labelKey.tr;

    return Semantics(
      button: true,
      label: '${data.value} $label',
      child: InkWell(
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  data.value,
                  maxLines: 1,
                  style: robotoBold.copyWith(
                    fontSize: Dimensions.fontSizeLarge,
                    color: colors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              if (data.showAction)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.fromSTEB(6, 4, 2, 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: robotoMedium.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Theme.of(context).primaryColor,
                      ),
                    ],
                  ),
                )
              else
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: robotoMedium.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    height: 1.25,
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
