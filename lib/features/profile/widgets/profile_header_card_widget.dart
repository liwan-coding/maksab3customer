import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/features/auth/widgets/auth_dialog_widget.dart';
import 'package:sixam_mart/features/favourite/controllers/favourite_controller.dart';
import 'package:sixam_mart/features/pro/widgets/pro_badge_avatar_widget.dart';
import 'package:sixam_mart/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart/features/profile/domain/models/userinfo_model.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/date_converter.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

class ProfileHeaderCardWidget extends StatelessWidget {
  const ProfileHeaderCardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProfileController>(builder: (profileController) {
      final bool isLoggedIn = AuthHelper.isLoggedIn();
      final bool isLoading = isLoggedIn && profileController.userInfoModel == null;
      final UserInfoModel? user = profileController.userInfoModel;
      final String imageUrl = (isLoggedIn && user != null) ? (user.imageFullUrl ?? '') : '';
      final AppColors colors = context.appColors;
      final Color quiet = Color.alphaBlend(colors.textPrimary.withValues(alpha: 0.62), colors.headerTint);

      return Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.fromSTEB(
          Dimensions.paddingSizeDefault,
          Dimensions.paddingSizeSmall,
          Dimensions.paddingSizeSmall,
          Dimensions.paddingSizeLarge,
        ),
        decoration: BoxDecoration(
          color: colors.headerTint,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Dimensions.radiusExtraLarge)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(imageUrl: imageUrl, isLoggedIn: isLoggedIn),
                const SizedBox(width: Dimensions.paddingSizeDefault),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: isLoading
                        ? const _NameShimmer()
                        : _IdentityText(user: user, isLoggedIn: isLoggedIn, quiet: quiet),
                  ),
                ),
                if (isLoggedIn && !isLoading)
                  IconButton(
                    tooltip: 'edit_profile'.tr,
                    onPressed: () => Get.toNamed(RouteHelper.getUpdateProfileRoute()),
                    icon: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.card,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.edit_outlined, size: 18, color: Theme.of(context).primaryColor),
                    ),
                  ),
              ],
            ),
            if (!isLoggedIn && !isLoading) ...[
              const SizedBox(height: Dimensions.paddingSizeDefault),
              Text(
                'for_more_personalised_and_smooth_experience'.tr,
                style: robotoRegular.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  height: 1.45,
                  color: quiet,
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),
              _LoginButton(profileController: profileController),
            ],
          ],
        ),
      );
    });
  }
}

class _IdentityText extends StatelessWidget {
  final UserInfoModel? user;
  final bool isLoggedIn;
  final Color quiet;

  const _IdentityText({required this.user, required this.isLoggedIn, required this.quiet});

  @override
  Widget build(BuildContext context) {
    final String name = _displayName(user, isLoggedIn);
    final String? contact = _contact(user, isLoggedIn, name);
    final String? joined = _joined(user, isLoggedIn);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: robotoBold.copyWith(
            fontSize: Dimensions.fontSizeExtraLarge,
            height: 1.25,
            color: context.appColors.textPrimary,
          ),
        ),
        if (contact != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              contact,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: quiet),
            ),
          ),
        ],
        if (joined != null) ...[
          const SizedBox(height: 2),
          Text(
            joined,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: quiet),
          ),
        ],
      ],
    );
  }

  String _displayName(UserInfoModel? user, bool isLoggedIn) {
    if (!isLoggedIn || user == null) return 'guest_user'.tr;
    final String name = '${user.fName ?? ''} ${user.lName ?? ''}'.trim();
    if (name.isNotEmpty) return name;
    final String phone = (user.phone ?? '').trim();
    if (phone.isNotEmpty) return phone;
    return 'guest_user'.tr;
  }

  String? _contact(UserInfoModel? user, bool isLoggedIn, String name) {
    if (!isLoggedIn || user == null) return null;
    final String phone = (user.phone ?? '').trim();
    if (phone.isNotEmpty && phone != name) return phone;
    final String email = (user.email ?? '').trim();
    if (email.isNotEmpty) return email;
    return null;
  }

  String? _joined(UserInfoModel? user, bool isLoggedIn) {
    final String? createdAt = user?.createdAt;
    if (!isLoggedIn || createdAt == null || createdAt.isEmpty) return null;
    final String formatted = DateConverter.containTAndZToUTCFormat(createdAt);
    if (formatted.isEmpty) return null;
    return '${'joined'.tr}: $formatted';
  }
}

class _Avatar extends StatelessWidget {
  final String imageUrl;
  final bool isLoggedIn;
  const _Avatar({required this.imageUrl, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    const double size = 72;
    final Widget avatar = Container(
      width: size,
      height: size,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).primaryColor, width: 2),
      ),
      child: ClipOval(
        child: CustomImage(
          image: imageUrl,
          placeholder: Images.guestIcon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheHeight: ImageCacheHelper.pixels(context, size),
          cacheWidth: ImageCacheHelper.pixels(context, size),
        ),
      ),
    );

    return isLoggedIn ? ProBadgeAvatarWidget(badgeSize: 26, child: avatar) : avatar;
  }
}

class _LoginButton extends StatelessWidget {
  final ProfileController profileController;
  const _LoginButton({required this.profileController});

  Future<void> _openLogin(BuildContext context) async {
    if (!ResponsiveHelper.isDesktop(context)) {
      Get.find<FavouriteController>().removeFavourite();
      await Get.toNamed(RouteHelper.getSignInRoute(Get.currentRoute));
      if (AuthHelper.isLoggedIn()) {
        await Get.find<FavouriteController>().getFavouriteList();
        profileController.getUserInfo();
      }
    } else {
      Get.dialog(const Center(child: AuthDialogWidget(exitFromApp: true, backFromThis: true)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: () => _openLogin(context),
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
          textStyle: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault),
        ),
        child: Text('login_signup'.tr),
      ),
    );
  }
}

class _NameShimmer extends StatelessWidget {
  const _NameShimmer();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ShimmerLine(width: 148),
        SizedBox(height: 8),
        _ShimmerLine(width: 96),
      ],
    );
  }
}

class _ShimmerLine extends StatelessWidget {
  final double width;
  const _ShimmerLine({required this.width});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        height: 14,
        width: width,
        decoration: BoxDecoration(
          color: context.appColors.textPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        ),
      ),
    );
  }
}
