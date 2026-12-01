import 'package:animated_flip_counter/animated_flip_counter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/styles.dart';

class PriceConverter {
  static final RegExp _thousandsSeparator = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');

  /// What a config that has not loaded yet falls back to. Maksab runs on Omani
  /// Rial (1 OMR = 1000 baisa), so 3 rather than 6amMart's stock 2.
  static const int fallbackDecimals = 3;

  /// Digits after the decimal point for every money value in the app: the
  /// backend's `digit_after_decimal_point`. The one place that number is read.
  static int get decimals {
    final int? digits = Get.isRegistered<SplashController>()
        ? Get.find<SplashController>().configModel?.digitAfterDecimalPoint : null;
    return (digits == null || digits < 0) ? fallbackDecimals : digits;
  }

  /// A money value as a bare number (no symbol, no grouping) at [decimals], for
  /// amount text fields and request parameters.
  static String toAmountString(double value) => value.toStringAsFixed(decimals);

  /// Lets an amount field take at most [decimals] digits after the point.
  static RegExp get amountInputPattern => RegExp(decimals > 0 ? '^\\d*\\.?\\d{0,$decimals}' : r'^\d*');

  static String convertPrice(double? price, {double? discount, String? discountType, bool forDM = false, bool isFoodVariation = false, String? formatedStringPrice, bool forTaxi = false, bool forMenuWallet = false}) {
    if(discount != null && discountType != null){
      if(discountType == 'amount' && !isFoodVariation) {
        price = price! - discount;
      }else if(discountType == 'percent') {
        price = price! - ((discount / 100) * price);
      }
    }
    bool isRightSide = Get.find<SplashController>().configModel!.currencySymbolDirection == 'right';

    if(forMenuWallet) {
      return '${isRightSide ? '' : '${Get.find<SplashController>().configModel!.currencySymbol!} '}'
          '${intl.NumberFormat.compact().format(price)}'
          '${isRightSide ? ' ${Get.find<SplashController>().configModel!.currencySymbol!}' : ''}';
    }

    if(forTaxi && price! > 100000) {
      return '${isRightSide ? '' : '${Get.find<SplashController>().configModel!.currencySymbol!} '}'
          '${intl.NumberFormat.compact().format(price)}'
          '${isRightSide ? ' ${Get.find<SplashController>().configModel!.currencySymbol!}' : ''}';
    }
    return '${isRightSide ? '' : '${Get.find<SplashController>().configModel!.currencySymbol!} '}'
        '${formatedStringPrice ?? toFixed(price!).toStringAsFixed(forDM ? 0 : decimals)
        .replaceAllMapped(_thousandsSeparator, (Match m) => '${m[1]},')}'
        '${isRightSide ? ' ${Get.find<SplashController>().configModel!.currencySymbol!}' : ''}';
  }

  static Widget convertAnimationPrice(double? price, {double? discount, String? discountType, bool forDM = false, TextStyle? textStyle}) {
    if(discount != null && discountType != null){
      if(discountType == 'amount') {
        price = price! - discount;
      }else if(discountType == 'percent') {
        price = price! - ((discount / 100) * price);
      }
    }
    bool isRightSide = Get.find<SplashController>().configModel!.currencySymbolDirection == 'right';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedFlipCounter(
        duration: const Duration(milliseconds: 500),
        value: toFixed(price!),
        textStyle: textStyle ?? robotoMedium,
        fractionDigits: forDM ? 0 : decimals,
        prefix: isRightSide ? '' : '${Get.find<SplashController>().configModel!.currencySymbol!} ',
        suffix: isRightSide ? '${Get.find<SplashController>().configModel!.currencySymbol!} ' : '',
      ),
    );
  }

  static double? convertWithDiscount(double? price, double? discount, String? discountType, {bool isFoodVariation = false}) {
    if(discountType == 'amount' && !isFoodVariation) {
      price = price! - discount!;
    }else if(discountType == 'percent') {
      price = price! - ((discount! / 100) * price);
    }
    return price;
  }

  static double calculation(double amount, double? discount, String type, int quantity) {
    double calculatedAmount = 0;
    if(type == 'amount' || type == 'fixed') {
      calculatedAmount = discount! * quantity;
    }else if(type == 'percent') {
      calculatedAmount = (discount! / 100) * (amount * quantity);
    }
    return calculatedAmount;
  }

  static String percentageCalculation(String price, String discount, String discountType) {
    return '$discount${discountType == 'percent' ? '%' : Get.find<SplashController>().configModel!.currencySymbol}';
  }

  static double toFixed(double val) {
    final int digits = decimals;
    num mod = power(10, digits);
    return (((val * mod).toPrecision(digits)).floor().toDouble() / mod);
  }

  static int power(int x, int n) {
    int retval = 1;
    for (int i = 0; i < n; i++) {
      retval *= x;
    }
    return retval;
  }

  static int get customTipIndex => AppConstants.tips.indexOf('custom');
  static int get noTipIndex => AppConstants.tips.indexOf('0');

  // The remembered pick is stored as the tip itself, never its row position, so
  // reordering the row cannot leave an old pick sitting on a different tip.
  static String tipToSave(int index) => (index >= 0 && index < AppConstants.tips.length)
      ? AppConstants.tips[index] : AppConstants.tips[noTipIndex];

  static int tipIndexFromSaved(String saved) {
    final int index = AppConstants.tips.indexOf(saved);
    return index == -1 ? noTipIndex : index;
  }

}