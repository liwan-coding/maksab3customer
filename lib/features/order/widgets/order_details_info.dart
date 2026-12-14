part of '../screens/order_details_new_screen.dart';

class _OrderDetailsInfo extends StatefulWidget {
  final OrderModel order;
  final double total;
  final List<OrderDetailsModel> orderDetails;
  final BillingValues billing;
  final bool? isDragable;
  final Future<void> Function()? onExpandSheet;

  const _OrderDetailsInfo({
    required this.order,
    required this.total,
    required this.orderDetails,
    required this.billing,
    this.isDragable = false,
    this.onExpandSheet,
  });

  @override
  State<_OrderDetailsInfo> createState() => _OrderDetailsInfoState();
}

class _OrderDetailsInfoState extends State<_OrderDetailsInfo> {
  final GlobalKey _billingKey = GlobalKey();

  Future<void> _scrollToBilling() async {
    await widget.onExpandSheet?.call();
    final BuildContext? billingContext = _billingKey.currentContext;
    if (billingContext == null || !billingContext.mounted) return;
    await Scrollable.ensureVisible(
      billingContext, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dividerColor = Theme.of(context).dividerColor;
    final hasItems = widget.orderDetails.isNotEmpty;
    final String otp = widget.order.otp?.trim() ?? '';
    final bool showVerification = widget.order.orderStatus != 'canceled'
        && (Get.find<SplashController>().configModel?.orderDeliveryVerification ?? false)
        && otp.isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault,
        widget.isDragable == true ? Dimensions.paddingSizeSmall : Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeLarge,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.isDragable == true && widget.order.deliveryMan != null) ...[
          DeliveryManSection(order: widget.order),
          const SizedBox(height: Dimensions.paddingSizeDefault),
        ],

        OrderItemStatusSection(order: widget.order, total: widget.total),

        if (showVerification) ...[
          const SizedBox(height: Dimensions.paddingSizeDefault),
          _VerificationCode(code: otp),
        ],

        const SizedBox(height: Dimensions.paddingSizeDefault),
        _TotalShortcut(total: widget.total, onTap: _scrollToBilling),

        Padding(
          padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _SectionBreak(color: dividerColor),

            if (widget.order.scheduled == 1) ...[
              ScheduledOrderBanner(order: widget.order),
              _SectionBreak(color: dividerColor),
            ],

            if (widget.isDragable != true && widget.order.deliveryMan != null) ...[
              DeliveryManSection(order: widget.order),
              const SizedBox(height: Dimensions.paddingSizeDefault),
            ],

            StoreUserAddressBlock(order: widget.order),

            if ((widget.order.deliveryInstruction != null || widget.order.unavailableItemNote != null || widget.order.orderNote != null || (widget.order.bringChangeAmount != null && widget.order.bringChangeAmount! > 0))) ...[
              const SizedBox(height: Dimensions.paddingSizeDefault),
              NotesCollapsible(order: widget.order),
            ],
          ]),
        ),

        if (PrescriptionSection.hasPrescription(widget.order)) ...[
          _SectionBreak(color: dividerColor),
          PrescriptionSection(order: widget.order),
        ],

        if (hasItems) ...[
          _SectionBreak(color: dividerColor),
          ItemInfoSection(orderDetails: widget.orderDetails),
        ],

        if (widget.order.orderType == 'parcel' && widget.order.parcelCategory != null) ...[
          _SectionBreak(color: dividerColor),
          ParcelTypeSection(order: widget.order),
        ],

        if((widget.order.payments != null && widget.order.payments!.isNotEmpty) || (widget.order.paymentMethod != null && widget.order.paymentMethod!.isNotEmpty)) ...[
          _SectionBreak(color: dividerColor),
          if(widget.order.payments != null && widget.order.payments!.isNotEmpty)
            PaymentMethodSection(payments: widget.order.payments!)
          else
            PaymentMethodSection(payments: [Payments(paymentMethod: widget.order.paymentMethod, amount: widget.order.orderAmount)]),

          // Renders nothing unless the payment never completed — see PaymentRetrySection.
          PaymentRetrySection(order: widget.order),
        ],

        _SectionBreak(color: dividerColor),
        BillingSummarySection(key: _billingKey, order: widget.order, billing: widget.billing),

      ]),
    );
  }
}

class _SectionBreak extends StatelessWidget {
  final Color color;

  const _SectionBreak({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Dimensions.paddingSizeLarge, bottom: Dimensions.paddingSizeDefault),
      child: Divider(height: 1, thickness: 1, color: color),
    );
  }
}

class _VerificationCode extends StatelessWidget {
  final String code;

  const _VerificationCode({required this.code});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color quiet = Color.alphaBlend(colors.textPrimary.withValues(alpha: 0.62), colors.headerTint);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: 14),
      decoration: BoxDecoration(
        color: colors.headerTint,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Row(children: [
        Expanded(
          child: Text(
            'delivery_verification_code'.tr,
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: quiet),
          ),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Text(
          code,
          textDirection: TextDirection.ltr,
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeOverLarge, letterSpacing: 2, color: colors.textPrimary),
        ),
      ]),
    );
  }
}

class _TotalShortcut extends StatelessWidget {
  final double total;
  final VoidCallback onTap;

  const _TotalShortcut({required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
        child: Row(children: [
          Expanded(
            child: Text(
              'total_amount'.tr,
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textSecondary),
            ),
          ),
          Text(
            PriceConverter.convertPrice(total),
            textDirection: TextDirection.ltr,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: colors.textPrimary),
          ),
          Icon(Icons.keyboard_arrow_down, size: 20, color: colors.textPrimary),
        ]),
      ),
    );
  }
}

class _BottomView extends StatelessWidget {
  final OrderController orderController;
  final OrderModel order;
  final bool parcel;
  final double totalPrice;
  final double subtotal;
  final BillingValues billing;
  final bool isCashOnDeliveryActive;
  final double? maxCodOrderAmount;
  final String? contactNumber;
  final VoidCallback onTrackOrder;

  const _BottomView({
    required this.orderController,
    required this.order,
    required this.parcel,
    required this.totalPrice,
    required this.subtotal,
    required this.billing,
    required this.isCashOnDeliveryActive,
    required this.maxCodOrderAmount,
    required this.contactNumber,
    required this.onTrackOrder,
  });

  @override
  Widget build(BuildContext context) {
    return parcel ? _ParcelBottomView(orderController: orderController, order: order, totalPrice: totalPrice, subtotal: subtotal, billing: billing, isCashOnDeliveryActive: isCashOnDeliveryActive,
    maxCodOrderAmount: maxCodOrderAmount, contactNumber: contactNumber, onTrackOrder: onTrackOrder)
    : _RegularBottomView(orderController: orderController, order: order, totalPrice: totalPrice, subtotal: subtotal, billing: billing, isCashOnDeliveryActive: isCashOnDeliveryActive,
    maxCodOrderAmount: maxCodOrderAmount, contactNumber: contactNumber, onTrackOrder: onTrackOrder);
  }
}

class _RegularBottomView extends StatelessWidget {
  final OrderController orderController;
  final OrderModel order;
  final double totalPrice;
  final double subtotal;
  final BillingValues billing;
  final bool isCashOnDeliveryActive;
  final double? maxCodOrderAmount;
  final String? contactNumber;
  final VoidCallback onTrackOrder;

  const _RegularBottomView({required this.orderController, required this.order, required this.totalPrice, required this.subtotal, required this.billing,
  required this.isCashOnDeliveryActive, required this.maxCodOrderAmount, required this.contactNumber, required this.onTrackOrder});

  @override
  Widget build(BuildContext context) {
    final showCancelButton = _ButtonVisibilityHelper.shouldShowCancelButton(order, orderController);
    final showReviewButton = _ButtonVisibilityHelper.shouldShowReviewButton(order, orderController);
    final showAnything = orderController.showCancelled || showCancelButton || showReviewButton;

    if (!showAnything) return const SizedBox.shrink();

    return _StickyBottomBar(
      child: Column(children: [
        if (!orderController.showCancelled) ...[

          if (showCancelButton)
            _CancelButtonRow(
              parcel: false,
              onCancelPressed: () {
                orderController.setOrderCancelReason('');
                Get.dialog(CancellationDialogueWidget(
                  orderId: order.id,
                  contactNumber: contactNumber,
                ));
              },
            ),
        ] else
          const _CancelledOrderView(),

        if (showReviewButton)
          _ReviewButton(orderController: orderController, order: order),
      ]),
    );
  }
}

class _ParcelBottomView extends StatelessWidget {
  final OrderController orderController;
  final OrderModel order;
  final double totalPrice;
  final double subtotal;
  final BillingValues billing;
  final bool isCashOnDeliveryActive;
  final double? maxCodOrderAmount;
  final String? contactNumber;
  final VoidCallback onTrackOrder;

  const _ParcelBottomView({
    required this.orderController,
    required this.order,
    required this.totalPrice,
    required this.subtotal,
    required this.billing,
    required this.isCashOnDeliveryActive,
    required this.maxCodOrderAmount,
    required this.contactNumber,
    required this.onTrackOrder,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final showCancelButton = _ButtonVisibilityHelper.shouldShowParcelCancelButton(order, orderController);
    final showReturnOtp = _ButtonVisibilityHelper.shouldShowParcelReturnOtp(order);
    final showReviewButton = _ButtonVisibilityHelper.shouldShowParcelReviewButton(order);
    final showSwitchToCodButton = _ButtonVisibilityHelper.shouldShowSwitchToCodButton(order, isCashOnDeliveryActive);
    final showAnything = orderController.showCancelled
        || showCancelButton
        || showReturnOtp
        || showReviewButton
        || showSwitchToCodButton;

    if (!showAnything) return const SizedBox.shrink();

    return _StickyBottomBar(
      child: Column(children: [
        if (!orderController.showCancelled) ...[

          if (showCancelButton)
            _CancelButtonRow(
              parcel: true,
              onCancelPressed: () {
                final isBeforePickup = ['pending', 'accepted', 'confirmed'].contains(order.orderStatus);
                final cancellationSheet = CancellationReasonBottomSheet(
                  isBeforePickup: isBeforePickup,
                  orderId: order.id,
                  contactNumber: contactNumber,
                  chargePayerSender: order.chargePayer == 'sender',
                  orderAmount: order.orderAmount ?? 0,
                  dmTips: order.dmTips ?? 0,
                );
                if (isDesktop) {
                  Get.dialog(Dialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                    insetPadding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                    clipBehavior: Clip.antiAliasWithSaveLayer,
                    child: cancellationSheet,
                  ));
                } else {
                  showCustomBottomSheet(child: cancellationSheet);
                }
              },
            ),

          if (showSwitchToCodButton)
            _SwitchToCodButton(
              orderController: orderController,
              order: order,
              parcel: true,
              totalPrice: totalPrice,
              maxCodOrderAmount: maxCodOrderAmount,
            ),
        ] else
          const _CancelledOrderView(),

        if (showReturnOtp) ...[
          _ParcelReturnOtpDisplay(order: order),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          _ParcelReturnSlider(
            orderController: orderController,
            order: order,
            contactNumber: contactNumber,
          ),
        ],

        if (showReviewButton)
          _ReviewButton(orderController: orderController, order: order),
      ]),
    );
  }
}

class _StickyBottomBar extends StatelessWidget {
  final Widget child;

  const _StickyBottomBar({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Theme.of(context).shadowColor, blurRadius: 12, offset: const Offset(0, -2))],
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeSmall,
      ),
      child: child,
    );
  }
}

class _CancelButtonRow extends StatelessWidget {
  final bool parcel;
  final VoidCallback onCancelPressed;

  const _CancelButtonRow({required this.parcel, required this.onCancelPressed});

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
      child: Row(children: [
        Expanded(
          child: CustomButton(
            color: errorColor.withValues(alpha: 0.10),
            onPressed: onCancelPressed,
            buttonText: parcel ? 'cancel_delivery'.tr : 'cancel_order'.tr,
            textColor: errorColor,
          ),
        ),
      ]),
    );
  }
}

class _SwitchToCodButton extends StatelessWidget {
  final OrderController orderController;
  final OrderModel order;
  final bool parcel;
  final double totalPrice;
  final double? maxCodOrderAmount;

  const _SwitchToCodButton({
    required this.orderController,
    required this.order,
    required this.parcel,
    required this.totalPrice,
    required this.maxCodOrderAmount,
  });

  bool _canSwitchToCashOnDelivery() {
    if (parcel) return true;
    return (maxCodOrderAmount != null && totalPrice < maxCodOrderAmount!) || maxCodOrderAmount == null || maxCodOrderAmount == 0;
  }

  @override
  Widget build(BuildContext context) {
    return CustomButton(
      buttonText: 'switch_to_cod'.tr,
      margin: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
      onPressed: () {
        Get.dialog(ConfirmationDialog(
          icon: Images.warning,
          description: 'are_you_sure_to_switch'.tr,
          onYesPressed: () {
            if (_canSwitchToCashOnDelivery()) {
              orderController.switchToCOD(order.id.toString());
            } else {
              if (Get.isDialogOpen!) Get.back();
              showCustomSnackBar('${'you_cant_order_more_then'.tr} ${PriceConverter.convertPrice(maxCodOrderAmount)} ${'in_cash_on_delivery'.tr}');
            }
          },
        ));
      },
    );
  }
}

class _CancelledOrderView extends StatelessWidget {
  const _CancelledOrderView();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 50,
      margin: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(width: 2, color: Theme.of(context).primaryColor),
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      ),
      child: Text(
        'order_cancelled'.tr,
        style: robotoMedium.copyWith(color: Theme.of(context).primaryColor),
      ),
    );
  }
}

class _ReviewButton extends StatelessWidget {
  final OrderController orderController;
  final OrderModel order;

  const _ReviewButton({required this.orderController, required this.order});

  @override
  Widget build(BuildContext context) {
    return CustomButton(
      buttonText: 'review'.tr,
      onPressed: () {
        // A bundle or BOGO line is unfolded into the items it delivered, each rated on its
        // own; both used to be skipped entirely, so nothing inside them could be reviewed.
        final List<OrderDetailsModel> orderDetailsList =
            ReviewableItemsHelper.from(orderController.orderDetails);

        Get.toNamed(RouteHelper.getReviewRoute(), arguments: RateReviewScreen(
          orderDetailsList: orderDetailsList,
          deliveryMan: order.deliveryMan,
          orderID: order.id,
          reviews: order.reviews,
        ));
      },
    );
  }
}

class _ParcelReturnOtpDisplay extends StatelessWidget {
  final OrderModel order;

  const _ParcelReturnOtpDisplay({required this.order});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(
        'parcel_returned_otp'.tr,
        style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
      ),

      Container(
        decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeExtraSmall,
            vertical: 2,
          ),
          child: Text(
            order.parcelCancellation!.returnOtp.toString(),
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
        ),
      ),
    ]);
  }
}

class _ParcelReturnSlider extends StatefulWidget {
  final OrderController orderController;
  final OrderModel order;
  final String? contactNumber;

  const _ParcelReturnSlider({
    required this.orderController,
    required this.order,
    required this.contactNumber,
  });

  @override
  State<_ParcelReturnSlider> createState() => _ParcelReturnSliderState();
}

class _ParcelReturnSliderState extends State<_ParcelReturnSlider> {
  static const double _sliderHeight = 60;
  static const double _sliderButtonSize = 50;
  static const double _sliderRadius = 10;
  static const double _sliderIconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width - (Dimensions.paddingSizeDefault * 2);
    return SliderButton(
      label: Text(
        'parcel_received'.tr,
        style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).primaryColor),
      ),
      dismissThresholds: 0.5,
      dismissible: false,
      shimmer: true,
      width: width,
      height: _sliderHeight,
      buttonSize: _sliderButtonSize,
      radius: _sliderRadius,
      icon: Center(
        child: Icon(
          Get.find<LocalizationController>().isLtr ? Icons.double_arrow_sharp : Icons.keyboard_arrow_left,
          color: Theme.of(context).cardColor,
          size: _sliderIconSize,
        ),
      ),
      isLtr: Get.find<LocalizationController>().isLtr,
      boxShadow: const BoxShadow(blurRadius: 0),
      buttonColor: Theme.of(context).primaryColor,
      backgroundColor: Theme.of(context).disabledColor.withValues(alpha: 0.1),
      baseColor: Theme.of(context).primaryColor,
      action: () async {
        final isSuccess = await widget.orderController.submitParcelReturn(
          orderId: widget.order.id!,
          returnOtp: widget.order.parcelCancellation!.returnOtp!,
          contactNumber: widget.contactNumber,
        );

        if (mounted && isSuccess) {
          showCustomSnackBar('parcel_returned_successfully'.tr, isError: false);
        }
      },
    );
  }
}

class _ButtonVisibilityHelper {
  static bool shouldShowCancelButton(OrderModel order, OrderController orderController) {
    final isUserLoggedIn = Get.find<AuthController>().isLoggedIn();
    final hasGuestOrderDetails = orderController.orderDetails != null && orderController.orderDetails!.isNotEmpty && orderController.orderDetails![0].isGuest == 1;

    final canCancel = isUserLoggedIn || hasGuestOrderDetails;

    return (order.orderStatus == 'pending' || order.orderStatus == 'failed') && canCancel;
  }

  static bool shouldShowParcelCancelButton(OrderModel order, OrderController orderController) {
    final isUserLoggedIn = Get.find<AuthController>().isLoggedIn();
    final isGuestLoggedIn = Get.find<AuthController>().isGuestLoggedIn();
    final hasGuestOrderDetails = orderController.orderDetails != null && orderController.orderDetails!.isNotEmpty && orderController.orderDetails![0].isGuest == 1;

    final canCancel = isUserLoggedIn || hasGuestOrderDetails;
    final cancellableStatuses = ['pending', 'accepted', 'confirmed', 'processing', 'handover', 'picked_up', 'failed'];

    if (isGuestLoggedIn) {
      return (order.orderStatus == 'pending' || order.orderStatus == 'failed') && canCancel;
    } else {
      return cancellableStatuses.contains(order.orderStatus) && canCancel;
    }
  }

  static bool shouldShowReviewButton(OrderModel order, OrderController orderController) {
    if (AuthHelper.isGuestLoggedIn()) return false;
    if (order.orderStatus != 'delivered') return false;
    return orderController.orderDetails!.isNotEmpty && orderController.orderDetails![0].itemCampaignId == null && _canReview(order.reviews, orderController);
  }

  static bool shouldShowParcelReviewButton(OrderModel order) {
    if (AuthHelper.isGuestLoggedIn()) return false;
    final canReview = order.orderStatus == 'delivered' || order.orderStatus == 'returned';
    if (!canReview) return false;
    return order.deliveryMan != null;
  }

  static bool _canReview(List<Reviews>? reviews, OrderController orderController) {
    if (AuthHelper.isLoggedIn()) {
      if (reviews != null && reviews.isNotEmpty) {
        for (int i = 0; i < orderController.orderDetails!.length; i++) {
          for (int j = 0; j < reviews.length; j++) {
            if (orderController.orderDetails![i].itemId == reviews[j].itemId) {
              return false;
            }
          }
        }
      }
    }
    return true;
  }

  static bool shouldShowSwitchToCodButton(OrderModel order, bool isCashOnDeliveryActive) {
    return order.orderStatus == 'pending' && order.paymentStatus == 'unpaid' && order.paymentMethod == 'digital_payment' && isCashOnDeliveryActive;
  }

  static bool shouldShowParcelReturnOtp(OrderModel order) {
    return order.orderStatus != 'returned' && order.parcelCancellation != null && order.parcelCancellation!.beforePickup == 0 && order.parcelCancellation!.returnOtp != null;
  }
}
