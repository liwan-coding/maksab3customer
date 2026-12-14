import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:sixam_mart/features/order/domain/models/order_model.dart';
import 'package:sixam_mart/helper/date_converter.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class ScheduledOrderBanner extends StatelessWidget {
  final OrderModel order;

  const ScheduledOrderBanner({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final String scheduledTime = order.scheduleAt != null ? DateConverter.dateTimeStringToDateTime(order.scheduleAt!) : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Row(children: [
        Icon(Icons.event_available_outlined, color: colors.textPrimary, size: 20),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(
            'scheduled_order'.tr,
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimary),
          ),
          if (scheduledTime.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              scheduledTime,
              textDirection: TextDirection.ltr,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondary),
            ),
          ],
        ])),
      ]),
    );
  }
}
