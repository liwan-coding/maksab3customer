import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/widgets/custom_button.dart';
import 'package:sixam_mart/common/widgets/footer_view.dart';
import 'package:sixam_mart/common/widgets/menu_drawer.dart';
import 'package:sixam_mart/common/widgets/web_menu_bar.dart';
import 'package:sixam_mart/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart/features/auth/widgets/auth_dialog_widget.dart';
import 'package:sixam_mart/features/checkout/screens/digital_payment_failed_screen.dart';
import 'package:sixam_mart/features/order/controllers/order_controller.dart';
import 'package:sixam_mart/features/order/domain/models/order_model.dart';
import 'package:sixam_mart/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/price_converter.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/helper/string_extension.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class OrderSuccessfulScreen extends StatefulWidget {
  final String? orderID;
  final String? contactPersonNumber;
  final bool? createAccount;
  final String guestId;
  const OrderSuccessfulScreen({super.key, required this.orderID, this.contactPersonNumber, this.createAccount = false, required this.guestId});

  @override
  State<OrderSuccessfulScreen> createState() => _OrderSuccessfulScreenState();
}

class _OrderSuccessfulScreenState extends State<OrderSuccessfulScreen> {

  String? orderId;

  @override
  void initState() {
    super.initState();

    orderId = widget.orderID!;
    if(widget.orderID != null) {
      if(widget.orderID!.contains('?')){
        var parts = widget.orderID!.split('?');
        String id = parts[0].trim();
        orderId = id;
      }
    }

    if(GetPlatform.isWeb) {
      Get.find<OrderController>().getPaymentFailedDetails(orderId);
    } else if(!widget.createAccount! && !GetPlatform.isWeb) {
      OrderController orderController = Get.find<OrderController>();

      Get.find<OrderController>().trackOrder(orderId.toString(), null, false, contactNumber: widget.contactPersonNumber).then((v) {
        if(orderController.trackModel != null) {
          bool success = orderController.trackModel!.paymentStatus == 'paid' || orderController.trackModel!.paymentMethod == 'cash_on_delivery'
              || orderController.trackModel!.paymentMethod == 'partial_payment' || orderController.trackModel!.paymentMethod == 'wallet';

          if (!success && !Get.isDialogOpen! && orderController.trackModel!.orderStatus != 'canceled' && Get.currentRoute.startsWith(RouteHelper.orderSuccess)) {
            Get.find<OrderController>().getPaymentFailedDetails(orderId);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        await Get.offAllNamed(RouteHelper.getInitialRoute());
      },
      child: Scaffold(
        backgroundColor: context.appColors.background,
        appBar: ResponsiveHelper.isDesktop(context) ? const WebMenuBar() : null,
        endDrawer: const MenuDrawer(),endDrawerEnableOpenDragGesture: false,
        body: GetBuilder<OrderController>(builder: (orderController){
          double total = 0;
          bool success = true;
          bool parcel = false;
          bool takeAway = false;
          // double? maximumCodOrderAmount;
          if(orderController.trackModel != null) {
            total = ((orderController.trackModel!.orderAmount! / 100) * Get.find<SplashController>().configModel!.loyaltyPointItemPurchasePoint!);
            success = orderController.trackModel!.paymentStatus == 'paid' || orderController.trackModel!.paymentMethod == 'cash_on_delivery'
              || orderController.trackModel!.paymentMethod == 'partial_payment' || orderController.trackModel!.paymentMethod == 'wallet';
            parcel = orderController.trackModel!.orderType == 'parcel';
            takeAway = orderController.trackModel!.orderType == 'take_away';
          }

          if(orderController.paymentModel != null && GetPlatform.isWeb) {
            success = orderController.paymentModel!.paymentStatus == 'paid'|| orderController.paymentModel!.paymentMethod == 'cash_on_delivery'
                /*|| orderController.trackModel!.paymentMethod == 'partial_payment' */ || orderController.paymentModel!.paymentMethod == 'wallet';
            total = ((orderController.paymentModel!.orderAmount! / 100) * Get.find<SplashController>().configModel!.loyaltyPointItemPurchasePoint!);
            parcel = orderController.paymentModel!.orderType == 'parcel';
            takeAway = orderController.paymentModel!.orderType == 'take_away';

          }

          if(GetPlatform.isWeb) {
            return orderController.paymentModel != null ? SingleChildScrollView(
              child: FooterView(child: success
                  ? Center(child: SizedBox(
                      width: 440,
                      child: _orderSuccessfulContent(total: total, parcel: parcel, takeAway: takeAway, success: success, pinActions: false),
                    ))
                  : const PaymentIncompleteView()),
            ) : const Center(child: CircularProgressIndicator.adaptive());
          }

          return orderController.trackModel != null || widget.createAccount!
              ? _orderSuccessfulContent(total: total, parcel: parcel, takeAway: takeAway, success: success, pinActions: true)
              : const Center(child: CircularProgressIndicator.adaptive());
        }),
      ),
    );
  }

  Widget _orderSuccessfulContent({required double total, required bool parcel, required bool takeAway, required bool success, required bool pinActions}) {
    final AppColors colors = context.appColors;
    final OrderModel? order = Get.find<OrderController>().trackModel;
    final bool paid = success && order?.paymentStatus == 'paid';
    final String title = !success
        ? 'your_order_is_failed_to_place'.tr
        : paid
            ? 'payment_successful'.tr
            : parcel
                ? 'you_placed_the_parcel_request_successfully'.tr
                : 'you_placed_the_order_successfully'.tr;
    final String detail = !success
        ? 'your_order_is_failed_to_place_because'.tr
        : parcel
            ? 'your_parcel_request_is_placed_successfully'.tr
            : takeAway
                ? 'your_takeaway_order_has_been_placed_successfully'.tr
                : 'your_order_is_placed_successfully'.tr;
    final double? amount = order?.orderAmount;
    final String method = _paymentMethodLabel(order?.paymentMethod);
    final bool showPoints = success && AuthHelper.isLoggedIn() && Get.find<SplashController>().configModel!.loyaltyPointStatus == 1 && total.floor() > 0;
    final int? parsedOrderId = int.tryParse(orderId ?? '');

    final Widget body = Padding(
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, 36, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
      child: Column(children: [
        _ResultMark(success: success),
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),
        Text(
          title,
          textAlign: TextAlign.center,
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeOverLarge, color: colors.textPrimary, height: 1.3),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textSecondary, height: 1.5),
        ),
        if(widget.createAccount!) Padding(
          padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
          child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('and_create_account_successfully'.tr, style: robotoMedium.copyWith(color: colors.textPrimary)),
            TextButton(
              onPressed: () {
                if(ResponsiveHelper.isDesktop(context)) {
                  Get.dialog(const Center(child: AuthDialogWidget(exitFromApp: false, backFromThis: false)));
                } else {
                  Get.toNamed(RouteHelper.getSignInRoute(RouteHelper.splash));
                }
              },
              child: Text('sign_in'.tr, style: robotoBold.copyWith(color: Theme.of(context).primaryColor)),
            ),
          ]),
        ),
        if(amount != null) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraLarge),
          Text(
            PriceConverter.convertPrice(amount),
            textAlign: TextAlign.center,
            style: robotoBold.copyWith(fontSize: 32, color: colors.textPrimary, height: 1.1),
          ),
        ],
        if(orderId != null && orderId!.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          SelectableText(
            '${'order'.tr} #$orderId',
            textAlign: TextAlign.center,
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textSecondary),
          ),
        ],
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),
        _Receipt(
          method: method,
          paid: paid,
          paymentStatus: order?.paymentStatus,
          success: success,
        ),
        if(showPoints) Padding(
          padding: const EdgeInsets.only(top: Dimensions.paddingSizeLarge),
          child: Text(
            '${'you_have_earned'.tr} ${total.floor()} ${'points_it_will_add_to'.tr}',
            textAlign: TextAlign.center,
            style: robotoRegular.copyWith(color: colors.textSecondary, fontSize: Dimensions.fontSizeDefault, height: 1.5),
          ),
        ),
      ]),
    );

    final Widget actions = Padding(
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, 0, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
      child: Column(children: [
        LayoutBuilder(builder: (context, constraints) {
          return CustomButton(
            width: constraints.maxWidth,
            buttonText: 'back_to_home'.tr,
            radius: Dimensions.radiusLarge,
            onPressed: () {
              if(AuthHelper.isLoggedIn()) {
                Get.find<AuthController>().saveEarningPoint(total.toStringAsFixed(0));
              }
              Get.offAllNamed(RouteHelper.getInitialRoute());
            },
          );
        }),
        if(parsedOrderId != null) TextButton(
          onPressed: () => Get.toNamed(RouteHelper.getOrderDetailsRoute(parsedOrderId, contactNumber: widget.contactPersonNumber)),
          child: Text('track_order'.tr, style: robotoBold.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeLarge)),
        ),
      ]),
    );

    if(!pinActions) {
      return Column(children: [
        body,
        actions,
        const SizedBox(height: Dimensions.paddingSizeLarge),
      ]);
    }

    return SafeArea(child: Column(children: [
      Expanded(child: SingleChildScrollView(child: body)),
      actions,
    ]));
  }
}

String _paymentMethodLabel(String? method) {
  if(method == null || method.isEmpty) {
    return '';
  }
  if(method == 'cash_on_delivery') {
    return 'cash_on_delivery'.tr;
  }
  if(method == 'wallet') {
    return 'wallet'.tr;
  }
  if(method == 'partial_payment') {
    return 'partial_payment'.tr;
  }
  if(method == 'offline_payment') {
    return 'offline_payment'.tr;
  }
  if(method == 'digital_payment') {
    return 'digital_payment'.tr;
  }
  return '${'digital_payment'.tr} (${method.replaceAll('_', ' ').toCapitalized()})';
}

class _ResultMark extends StatefulWidget {
  final bool success;
  const _ResultMark({required this.success});

  @override
  State<_ResultMark> createState() => _ResultMarkState();
}

class _ResultMarkState extends State<_ResultMark> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(!mounted) {
        return;
      }
      if(MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = widget.success ? context.appColors.success : context.appColors.warning;
    final Animation<double> scale = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    return FadeTransition(
      opacity: _controller,
      child: ScaleTransition(
        scale: scale,
        child: Container(
          width: 112,
          height: 112,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: ExcludeSemantics(
              child: Icon(
                widget.success ? Icons.check_rounded : Icons.close_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  final String method;
  final bool paid;
  final String? paymentStatus;
  final bool success;
  const _Receipt({
    required this.method, required this.paid, required this.paymentStatus, required this.success,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final OrderModel? order = Get.find<OrderController>().trackModel;
    final double proSavings = (order?.proDiscount ?? 0) + (order?.deliveryFeeReductionAmount ?? 0);
    final bool showPro = success && Get.find<ProfileController>().proStatus && proSavings > 0;
    final List<Widget> rows = <Widget>[];

    if(method.isNotEmpty) {
      rows.add(_fact(context, 'payment_method'.tr, method));
    }
    if(paymentStatus != null && paymentStatus!.isNotEmpty) {
      rows.add(_fact(
        context,
        'payment_status'.tr,
        paid ? 'paid'.tr : paymentStatus!.tr,
        valueColor: paid ? colors.success : colors.textPrimary,
      ));
    }
    if(showPro) {
      rows.add(_fact(context, 'you_saved'.tr, '${PriceConverter.convertPrice(proSavings)} ${'with_pro'.tr}', valueColor: colors.offer));
    }
    if(rows.isEmpty) {
      return const SizedBox.shrink();
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
        child: Column(children: [
          for(int i = 0; i < rows.length; i++) ...[
            if(i > 0) Divider(height: 1, thickness: 1, color: colors.border),
            rows[i],
          ],
        ]),
      ),
    );
  }

  Widget _fact(BuildContext context, String label, String value, {Color? valueColor}) {
    final AppColors colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(label, style: robotoRegular.copyWith(color: colors.textSecondary, fontSize: Dimensions.fontSizeDefault, height: 1.4))),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Flexible(child: Text(value, textAlign: TextAlign.end, style: robotoMedium.copyWith(color: valueColor ?? colors.textPrimary, fontSize: Dimensions.fontSizeDefault, height: 1.4))),
      ]),
    );
  }
}
