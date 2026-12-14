import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/features/chat/domain/models/conversation_model.dart';
import 'package:sixam_mart/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart/features/order/domain/models/order_model.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';
import 'package:url_launcher/url_launcher_string.dart';

class DeliveryManSection extends StatelessWidget {
  final OrderModel order;

  const DeliveryManSection({super.key, required this.order});

  Future<void> _call() async {
    final phone = order.deliveryMan?.phone;
    if (phone == null || phone.isEmpty) {
      showCustomSnackBar('${'can_not_launch'.tr} -');
      return;
    }
    if (await canLaunchUrlString('tel:$phone')) {
      await launchUrlString('tel:$phone', mode: LaunchMode.externalApplication);
    } else {
      showCustomSnackBar('${'can_not_launch'.tr} $phone');
    }
  }

  Future<void> _chat() async {
    final dm = order.deliveryMan;
    if (dm == null) return;
    await Get.toNamed(RouteHelper.getChatRoute(
      notificationBody: NotificationBodyModel(deliverymanId: dm.id, orderId: int.tryParse(order.id.toString())),
      user: User(id: dm.id, fName: dm.fName, lName: dm.lName, imageFullUrl: dm.imageFullUrl),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final deliveryMan = order.deliveryMan!;
    final name = '${deliveryMan.fName ?? ''} ${deliveryMan.lName ?? ''}'.trim();
    final AppColors colors = context.appColors;
    final String imageUrl = deliveryMan.imageFullUrl ?? '';
    final bool showContactActions = order.deliveryMan != null;

    return Row(children: [
      ClipOval(
        child: imageUrl.isEmpty
            ? Container(
                width: 44,
                height: 44,
                color: colors.surfaceMuted,
                alignment: Alignment.center,
                child: Icon(Icons.directions_bike_outlined, size: 22, color: colors.textPrimary),
              )
            : CustomImage(image: imageUrl, height: 44, width: 44, fit: BoxFit.cover),
      ),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(name.isEmpty ? '-' : name.capitalize!, style: robotoBold.copyWith(color: colors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Row(children: [
            Icon(Icons.star_rounded, color: colors.rating, size: 16),
            const SizedBox(width: 2),
            Text(
              (deliveryMan.avgRating ?? 0).toStringAsFixed(1),
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textPrimary),
            ),
            const SizedBox(width: 4),
            Text(
              '(${deliveryMan.ratingCount ?? 0})',
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondary),
            ),
          ]),
        ]),
      ),

      if (showContactActions) ...[
        _ContactAction(icon: Images.newCallIcon, onTap: _call),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),
        _ContactAction(icon: Images.chattingIcon, onTap: _chat),
      ],
    ]);
  }
}

class _ContactAction extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;

  const _ContactAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Image.asset(icon, width: 20, height: 20),
      ),
    );
  }
}
