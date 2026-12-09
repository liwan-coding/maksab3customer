import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/theme/brand/active_brand.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

String? _pendingMessage;

/// Modern floating snackbar (replaces the old Fluttertoast). Same signature as
/// before so every existing call site keeps working — `getXSnackBar` is accepted
/// for compatibility but no longer changes behaviour.
void showCustomSnackBar(String? message, {bool isError = true, bool getXSnackBar = false, int? showDuration, double? bottomMargin, String? actionLabel, VoidCallback? onAction}) {
  if (message == null || message.isEmpty) return;

  // Closing a visible snackbar finishes asynchronously and cancelled whatever was
  // shown in the same turn, so this queues behind it and drops only a repeat.
  if (message == _pendingMessage) return;
  _pendingMessage = message;

  final BuildContext? context = Get.context;
  final Color background = isError
      ? (context == null ? ActiveBrand.light.error : Theme.of(context).colorScheme.error)
      : (context == null ? ActiveBrand.light.success : (Theme.of(context).extension<AppColors>()?.success ?? ActiveBrand.light.success));

  Get.showSnackbar(GetSnackBar(
    snackbarStatus: (SnackbarStatus? status) {
      if (status == SnackbarStatus.CLOSED && _pendingMessage == message) {
        _pendingMessage = null;
      }
    },
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: background,
    borderRadius: Dimensions.radiusDefault,
    margin: EdgeInsets.fromLTRB(
      Dimensions.paddingSizeDefault, 0, Dimensions.paddingSizeDefault, bottomMargin ?? Dimensions.paddingSizeDefault,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeDefault,
    ),
    duration: Duration(seconds: showDuration ?? 2),
    animationDuration: const Duration(milliseconds: 350),
    forwardAnimationCurve: Curves.easeOutCirc,
    reverseAnimationCurve: Curves.easeInCirc,
    isDismissible: true,
    dismissDirection: DismissDirection.horizontal,
    boxShadows: <BoxShadow>[
      BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4)),
    ],
    mainButton: (actionLabel != null && onAction != null) ? TextButton(
      onPressed: () {
        Get.closeAllSnackbars();
        onAction();
      },
      child: Text(actionLabel, style: robotoMedium.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeDefault)),
    ) : null,
    messageText: Row(children: <Widget>[
      Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: Colors.white, size: 22),
      const SizedBox(width: Dimensions.paddingSizeSmall),
      Expanded(
        child: Text(
          message,
          style: robotoMedium.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeDefault),
        ),
      ),
    ]),
  ));
}
