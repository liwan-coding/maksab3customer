part of '../screens/order_details_new_screen.dart';

class _OrderDetailsStatus extends StatelessWidget {
  final OrderModel order;
  final bool ongoing;
  final bool embedded;

  const _OrderDetailsStatus({required this.order, required this.ongoing, this.embedded = false});

  void _showHistorySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => OrderStatusHistorySheet(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFood = order.moduleType == 'food';
    // to the real delivery window.
    final bool hasEta = order.eta?.hasWindow ?? false;
    final showTimer = isFood  && ongoing  && !hasEta  && DateConverter.isBeforeTime(order.scheduleAt)
        && (Get.find<SplashController>().getModuleConfig(order.moduleType).newVariation ?? false);

    final bool isScheduledAhead = order.scheduled == 1 && order.scheduleAt != null
        && ongoing && !DateConverter.isBeforeTime(order.scheduleAt);
    final _StatusContent content = _StatusContent.resolve(order.orderType, order.orderStatus);
    final AppColors colors = context.appColors;
    final Color quiet = Color.alphaBlend(colors.textPrimary.withValues(alpha: 0.62), colors.headerTint);
    final bool largeArt = order.orderStatus == 'pending' || (order.orderStatus == 'processing' && order.moduleType == 'food');
    final double artSize = largeArt ? 72 : 56;

    final Widget band = Material(
      color: colors.headerTint,
      borderRadius: embedded ? BorderRadius.circular(Dimensions.radiusDefault) : const BorderRadius.vertical(bottom: Radius.circular(Dimensions.radiusExtraLarge)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showHistorySheet(context),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            Dimensions.paddingSizeDefault,
            embedded ? Dimensions.paddingSizeSmall : Dimensions.paddingSizeExtraSmall,
            Dimensions.paddingSizeSmall,
            embedded ? Dimensions.paddingSizeSmall : Dimensions.paddingSizeLarge,
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (hasEta)
                  _OrderEtaHeadline(eta: order.eta!)
                else if (isScheduledAhead)
                  _ScheduledHeadline(scheduleAt: order.scheduleAt!)
                else if (showTimer)
                  _RestaurantTimer(order: order)
                else
                  Text(
                    content.title,
                    style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: colors.textPrimary),
                  ),

                const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                Text(
                  content.sentence,
                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: quiet),
                ),
              ]),
            ),

            const SizedBox(width: Dimensions.paddingSizeSmall),

            Image.asset(
              _StatusBannerImage.resolve(order.moduleType, order.orderStatus),
              width: artSize,
              height: artSize,
              fit: BoxFit.contain,
              cacheWidth: ImageCacheHelper.pixels(context, artSize),
              cacheHeight: ImageCacheHelper.pixels(context, artSize),
            ),

            Icon(Icons.chevron_right, size: 22, color: colors.textPrimary),
          ]),
        ),
      ),
    );

    if (!embedded) return band;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall),
      child: band,
    );
  }
}

class _OrderEtaHeadline extends StatelessWidget {
  final OrderEta eta;

  const _OrderEtaHeadline({required this.eta});

  @override
  Widget build(BuildContext context) {
    final bool overdue = eta.overdue ?? false;
    final String window = eta.window?.trim() ?? '';
    final String text = eta.text?.trim() ?? '';
    final bool showingWindow = window.isNotEmpty;
    final String label = showingWindow ? window : text;
    if (label.isEmpty) return const SizedBox.shrink();
    final DateTime? date = eta.windowDate;
    final DateTime? endDate = eta.windowEndDate;
    final bool spansDays = date != null && endDate != null && !DateUtils.isSameDay(date, endDate);
    final bool showDate = showingWindow && date != null && (spansDays || !DateConverter.isSameCalendarDay(date));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(
        label,
        style: robotoBold.copyWith(
          fontSize: Dimensions.fontSizeExtraLarge,
          color: overdue ? Theme.of(context).colorScheme.error : null,
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1, overflow: TextOverflow.ellipsis,
      ),

      if (showDate)
        Text(
          spansDays
              ? '${DateConverter.dateToTodayTomorrowLabel(date)} - ${DateConverter.dateToTodayTomorrowLabel(endDate)}'
              : DateConverter.dateToTodayTomorrowLabel(date),
          style: robotoRegular.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Color.alphaBlend(context.appColors.textPrimary.withValues(alpha: 0.62), context.appColors.headerTint),
          ),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
    ]);
  }
}

class _ScheduledHeadline extends StatelessWidget {
  final String scheduleAt;

  const _ScheduledHeadline({required this.scheduleAt});

  @override
  Widget build(BuildContext context) {
    if (DateConverter.apiStringToDateOrNull(scheduleAt) == null) {
      return const SizedBox.shrink();
    }
    final String slot = DateConverter.dateTimeStringToDateTime(scheduleAt);
    if (slot.isEmpty) return const SizedBox.shrink();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(
        'scheduled_at'.tr,
        style: robotoRegular.copyWith(
          fontSize: Dimensions.fontSizeSmall,
          color: Color.alphaBlend(context.appColors.textPrimary.withValues(alpha: 0.62), context.appColors.headerTint),
        ),
      ),

      Text(
        slot,
        style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
        textDirection: TextDirection.ltr,
        maxLines: 1, overflow: TextOverflow.ellipsis,
      ),
    ]);
  }
}

class _RestaurantTimer extends StatelessWidget {
  final OrderModel order;

  const _RestaurantTimer({required this.order});

  @override
  Widget build(BuildContext context) {
    final minutes = DateConverter.differenceInMinute(
      order.store!.deliveryTime,
      order.createdAt,
      order.processingTime,
      order.scheduleAt,
    );
    final range = minutes < 5 ? '1 - 5' : '${minutes - 5} - $minutes';

    return Text(
      "$range ${'mins'.tr}".capitalize!,
      style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge),
      textDirection: TextDirection.ltr,
    );
  }
}

class _StatusBannerImage {
  static String resolve(String? moduleType, String? status) {
    if (status == 'pending') {
      return Images.pendingOrderDetails;
    } else if (status == 'confirmed' || status == 'accepted') {
      return Images.confirmedGif;
    } else if (status == 'processing') {
      if (moduleType == 'food') {
        return Images.preparingFoodOrderDetails;
      } else if (moduleType == 'grocery') {
        return Images.preparingGroceryOrderDetails;
      } else {
        return Images.processingGif;
      }
    } else if (status == 'handover' || status == 'picked_up') {
      return Images.onTheWayGif;
    } else if (status == 'delivered') {
      return Images.taxiCompletedGif;
    } else if (status == 'canceled') {
      return Images.cancelGif;
    } else if (status == 'failed') {
      return Images.unverifiedIcon;
    }

    return Images.ongoingAnimation;
  }
}

class _StatusContent {
  final String title;
  final String sentence;
  const _StatusContent({required this.title, required this.sentence});

  static _StatusContent resolve(String? orderType, String? status) {
    if (orderType == 'parcel') {
      return _StatusContent(title: _parcelTitle(status), sentence: _parcelSentence(status));
    }
    return _StatusContent(title: _StatusTitle.resolve(status), sentence: _StatusSentence.resolve(status));
  }

  static String _parcelTitle(String? status) {
    switch (status) {
      case 'pending':
        return 'request_placed'.tr;
      case 'delivered':
        return 'delivered'.tr;
      case 'canceled':
        return 'request_cancelled'.tr;
      case 'failed':
        return 'order_cancelled'.tr;
      default:
        return (status ?? '').tr;
    }
  }

  static String _parcelSentence(String? status) {
    switch (status) {
      case 'pending':
        return 'we_are_processing_your_request_confirmation_coming_soon'.tr;
      case 'confirmed':
      case 'accepted':
      case 'processing':
      case 'handover':
        return 'your_request_is_confirmed_a_rider_will_pick_it_up_soon'.tr;
      case 'picked_up':
      case 'out_for_delivery':
        return 'your_parcel_is_on_the_way_to_the_destination'.tr;
      case 'delivered':
        return 'reached_your_destination_thanks_for_choosing'.tr;
      case 'canceled':
        return 'your_delivery_request_has_been_cancelled'.tr;
      case 'failed':
        return 'order_cancelled'.tr;
      default:
        return (status ?? '').tr;
    }
  }
}

class _StatusTitle {
  static String resolve(String? status) {
    if (status == 'delivered') return 'order_delivered'.tr;
    return (status ?? '').tr;
  }
}

class _StatusSentence {
  static String resolve(String? status) {
    switch (status) {
      case 'pending':
        return 'your_order_has_been_placed_waiting_for_confirmation'.tr;
      case 'confirmed':
      case 'accepted':
      case 'processing':
      case 'handover':
        return 'your_order_is_confirmed_and_being_prepared'.tr;
      case 'picked_up':
        return 'order_picked_up_on_the_way'.tr;
      case 'delivered':
        return 'enjoy_your_food'.tr;
      case 'canceled':
      case 'failed':
        return 'order_cancelled'.tr;
      default:
        return (status ?? '').tr;
    }
  }
}
