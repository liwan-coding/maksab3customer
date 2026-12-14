import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:sixam_mart/features/order/domain/models/order_model.dart';
import 'package:sixam_mart/features/order/widgets/order_details_info_widgets/order_item_status_section.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

class OrderStatusHistorySheet extends StatelessWidget {
  final OrderModel order;

  const OrderStatusHistorySheet({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final List<_HistoryStep> steps = _buildSteps(order);
    final int currentIndex = steps.indexWhere((_HistoryStep step) => step.isCompleted);
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.paddingSizeDefault,
              Dimensions.paddingSizeSmall,
              Dimensions.paddingSizeDefault,
              Dimensions.paddingSizeLarge,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: _SheetHandle()),
              const SizedBox(height: Dimensions.paddingSizeDefault),
              _SheetHeader(order: order),
              const SizedBox(height: Dimensions.paddingSizeLarge),
              for (int i = 0; i < steps.length; i++)
                _StatusHistoryStep(
                  step: steps[i],
                  isCurrent: i == currentIndex,
                  isLast: i == steps.length - 1,
                  lineActive: steps[i].isCompleted,
                ),
            ]),
          ),
        ),
      ),
    );
  }

  static String? _resolveOwnTimestamp(String? specific, String matchStatus, OrderModel order) {
    return specific ?? (order.orderStatus == matchStatus ? order.updatedAt : null);
  }

  static List<_HistoryStep> _buildSteps(OrderModel order) {
    final conditionalSteps = [
      _HistoryStep(
        kind: _StepKind.cancelled,
        label: 'cancelled'.tr,
        description: 'order_cancelled'.tr,
        timestamp: _resolveOwnTimestamp(order.canceled, 'canceled', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.refunded,
        label: 'refunded'.tr,
        description: 'refund_completed'.tr,
        timestamp: order.refunded,
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.refundRequested,
        label: 'refund_requested'.tr,
        description: 'refund_requested_description'.tr,
        timestamp: _resolveOwnTimestamp(order.refundRequested, 'refund_requested', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.failed,
        label: 'failed'.tr,
        description: 'payment_failed_description'.tr,
        timestamp: _resolveOwnTimestamp(order.failed, 'failed', order),
        order: order,
      ),
    ].where((s) => s.isCompleted);

    final happyPathSteps = [
      _HistoryStep(
        kind: _StepKind.delivered,
        label: 'delivered'.tr,
        description: 'will_enjoy_your_food'.tr,
        timestamp: _resolveOwnTimestamp(order.delivered, 'delivered', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.onTheWay,
        label: 'out_for_delivery'.tr,
        description: 'after_handover'.tr,
        timestamp: _resolveOwnTimestamp(order.pickedUp, 'picked_up', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.handover,
        label: 'order_handover'.tr,
        description: 'after_preparation'.tr,
        timestamp: _resolveOwnTimestamp(order.handover, 'handover', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.preparing,
        label: 'preparing_item'.tr,
        description: 'your_item_are_preparing'.tr,
        timestamp: _resolveOwnTimestamp(order.processing, 'processing', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.confirmed,
        label: 'order_confirmed'.tr,
        description: 'waiting_for_confirmation'.tr,
        timestamp: _resolveOwnTimestamp(order.confirmed, 'confirmed', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.accepted,
        label: 'order_accepted'.tr,
        description: 'waiting_for_preparation'.tr,
        timestamp: _resolveOwnTimestamp(order.accepted, 'accepted', order),
        order: order,
      ),
      _HistoryStep(
        kind: _StepKind.placed,
        label: 'order_placed'.tr,
        description: 'waiting_for_confirmation'.tr,
        timestamp: order.pending ?? order.createdAt,
        order: order,
      ),
    ];

    String? lastKnownTimestamp;
    for (final step in happyPathSteps) {
      if (step.isCompleted) {
        lastKnownTimestamp = step.resolvedTimestamp;
      } else if (lastKnownTimestamp != null) {
        step.resolvedTimestamp = lastKnownTimestamp;
      }
    }

    return [...conditionalSteps, ...happyPathSteps];
  }
}

enum _StepKind {
  placed,
  accepted,
  confirmed,
  preparing,
  handover,
  onTheWay,
  delivered,
  cancelled,
  refunded,
  refundRequested,
  failed,
}

class _HistoryStep {
  final _StepKind kind;
  final String label;
  final String description;
  final String? timestamp;
  final OrderModel order;
  String? resolvedTimestamp;

  _HistoryStep({
    required this.kind,
    required this.label,
    required this.description,
    required this.timestamp,
    required this.order,
  }) : resolvedTimestamp = timestamp;

  bool get isCompleted => resolvedTimestamp != null && resolvedTimestamp!.trim().isNotEmpty;

  bool get isNegative => kind == _StepKind.cancelled
      || kind == _StepKind.failed
      || kind == _StepKind.refunded
      || kind == _StepKind.refundRequested;

  IconData get icon {
    final bool food = order.moduleType == 'food';
    final bool parcel = order.orderType == 'parcel';
    switch (kind) {
      case _StepKind.placed:
        return Icons.receipt_long_rounded;
      case _StepKind.accepted:
        return Icons.storefront_rounded;
      case _StepKind.confirmed:
        return Icons.verified_rounded;
      case _StepKind.preparing:
        return food ? Icons.soup_kitchen_rounded : Icons.inventory_2_rounded;
      case _StepKind.handover:
        return Icons.shopping_bag_rounded;
      case _StepKind.onTheWay:
        return (parcel || !food) ? Icons.local_shipping_rounded : Icons.delivery_dining_rounded;
      case _StepKind.delivered:
        return Icons.home_rounded;
      case _StepKind.cancelled:
        return Icons.cancel_rounded;
      case _StepKind.refunded:
        return Icons.replay_rounded;
      case _StepKind.refundRequested:
        return Icons.assignment_return_rounded;
      case _StepKind.failed:
        return Icons.credit_card_off_rounded;
    }
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: context.appColors.border,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  final OrderModel order;

  const _SheetHeader({required this.order});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final String status = (order.orderStatus ?? '').toLowerCase();
    final StatusBadgeColors badge = StatusBadgeColors.resolve(context, status);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Text(
            'order_history'.tr,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimary),
          ),
        ),
        IconButton(
          onPressed: () => Get.back(),
          tooltip: 'close'.tr,
          icon: const Icon(Icons.close, size: 20),
          style: IconButton.styleFrom(
            backgroundColor: colors.surfaceMuted,
            foregroundColor: colors.textPrimary,
            fixedSize: const Size(44, 44),
            minimumSize: const Size(44, 44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ]),
      const SizedBox(height: Dimensions.paddingSizeDefault),
      DecoratedBox(
        decoration: BoxDecoration(
          color: colors.headerTint,
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        ),
          child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (order.id != null)
                  Text(
                    '#${order.id}',
                    style: robotoBold.copyWith(
                      fontSize: Dimensions.fontSizeExtraLarge,
                      color: colors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                if (status.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badge.background,
                      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    ),
                    child: Text(
                      status.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: badge.text),
                    ),
                  ),
                ],
              ]),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Image.asset(
              _statusArt(order),
              width: 72,
              height: 72,
              fit: BoxFit.contain,
            ),
          ]),
        ),
      ),
    ]);
  }

  static String _statusArt(OrderModel order) {
    final String? status = order.orderStatus;
    if (status == 'pending') return Images.pendingOrderDetails;
    if (status == 'confirmed' || status == 'accepted') return Images.confirmedGif;
    if (status == 'processing') {
      if (order.moduleType == 'food') return Images.preparingFoodOrderDetails;
      if (order.moduleType == 'grocery') return Images.preparingGroceryOrderDetails;
      return Images.processingGif;
    }
    if (status == 'handover' || status == 'picked_up') return Images.onTheWayGif;
    if (status == 'delivered') return Images.taxiCompletedGif;
    if (status == 'canceled') return Images.cancelGif;
    if (status == 'failed') return Images.unverifiedIcon;
    return Images.ongoingAnimation;
  }
}

class _StatusHistoryStep extends StatelessWidget {
  static const double _band = 32;
  static const double _railGap = 12;
  static const double _stepGap = 16;

  final _HistoryStep step;
  final bool isCurrent;
  final bool isLast;
  final bool lineActive;

  const _StatusHistoryStep({
    required this.step,
    required this.isCurrent,
    required this.isLast,
    required this.lineActive,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color tone = step.isNegative ? Theme.of(context).colorScheme.error : Theme.of(context).primaryColor;
    final bool completed = step.isCompleted;
    final String? detail = completed ? _dateLabel(step.resolvedTimestamp!) : step.description;
    final String spoken = completed
        ? '${step.label}, ${_formatSpoken(step.resolvedTimestamp!)}'
        : '${step.label}. ${step.description}';

    return Semantics(
      container: true,
      selected: isCurrent,
      label: spoken,
      child: ExcludeSemantics(
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: _band,
              child: Column(children: [
                SizedBox(
                  height: _band,
                  child: Center(
                    child: _StepMarker(
                      icon: step.icon,
                      tone: tone,
                      isCurrent: isCurrent,
                      completed: completed,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: lineActive ? tone.withValues(alpha: 0.45) : colors.border,
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: _railGap),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : _stepGap),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? (step.isNegative ? tone.withValues(alpha: 0.08) : colors.headerTint)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      height: _band,
                      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Expanded(
                          child: Text(
                            step.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (isCurrent ? robotoBold : robotoMedium).copyWith(
                              fontSize: Dimensions.fontSizeDefault,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        if (completed) ...[
                          const SizedBox(width: 12),
                          Text(
                            _timeLabel(step.resolvedTimestamp!),
                            textDirection: TextDirection.ltr,
                            style: robotoMedium.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: colors.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ]),
                    ),
                    if (detail != null && detail.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 2),
                        child: Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: completed ? TextDirection.ltr : null,
                          style: robotoRegular.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            height: 1.3,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  static String _formatSpoken(String raw) {
    try {
      return DateFormat('d MMM y, h:mm a').format(DateTime.parse(raw).toLocal());
    } catch (_) {
      return raw;
    }
  }

  static String _timeLabel(String raw) {
    try {
      return DateFormat('h:mm a').format(DateTime.parse(raw).toLocal());
    } catch (_) {
      return raw;
    }
  }

  static String? _dateLabel(String raw) {
    try {
      return DateFormat('d MMM').format(DateTime.parse(raw).toLocal());
    } catch (_) {
      return null;
    }
  }
}

class _StepMarker extends StatelessWidget {
  static const double size = 32;

  final IconData icon;
  final Color tone;
  final bool isCurrent;
  final bool completed;

  const _StepMarker({
    required this.icon,
    required this.tone,
    required this.isCurrent,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color background = !completed
        ? colors.surfaceMuted
        : tone.withValues(alpha: isCurrent ? 0.16 : 0.12);
    final Color foreground = completed ? tone : colors.textSecondary;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: isCurrent ? Border.all(color: tone, width: 1.5) : null,
      ),
      child: Icon(icon, size: 16, color: foreground),
    );
  }
}
