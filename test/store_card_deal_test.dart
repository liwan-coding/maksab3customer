import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/widgets/featured_store_card.dart';
import 'package:sixam_mart/features/store/domain/models/store_model.dart';

/// The headline deal the store card prints on the photo. It replaces the
/// card's first offer chip, so it must appear for exactly the stores that chip
/// appeared for, and read correctly in every shipped language.

Map<String, String> _lang(String code) =>
    (jsonDecode(File('assets/language/$code.json').readAsStringSync()) as Map<String, dynamic>)
        .map((String k, dynamic v) => MapEntry<String, String>(k, v.toString()));

Store _store({double? discount, String? type, bool freeDelivery = false}) => Store(
  discount: discount == null ? null : Discount(discount: discount, discountType: type),
  freeDelivery: freeDelivery,
);

StoreDeal? _deal(Store s, {bool right = false}) => StoreDeal.of(s, currencySymbol: 'OMR', isCurrencyRight: right);

void main() {
  setUp(() {
    Get.reset();
    Get.addTranslations(<String, Map<String, String>>{
      'en_US': _lang('en'), 'ar_SA': _lang('ar'), 'es_ES': _lang('es'), 'bn_BN': _lang('bn'),
    });
    Get.locale = const Locale('en', 'US');
  });

  group('which stores get a deal', () {
    test('none without a discount or free delivery', () {
      expect(_deal(_store()), isNull);
      expect(_deal(_store(discount: 0, type: 'percent')), isNull, reason: 'the old chip hid a zero discount');
    });

    test('a discount wins over free delivery', () {
      final StoreDeal deal = _deal(_store(discount: 20, type: 'percent', freeDelivery: true))!;
      expect(deal.isFreeDelivery, isFalse);
      expect(deal.amount, '20%');
    });

    test('free delivery when that is all the store offers', () {
      expect(_deal(_store(freeDelivery: true))!.isFreeDelivery, isTrue);
    });

    test('a negative discount still reads as free delivery, as the old chip did', () {
      expect(_deal(_store(discount: -5, type: 'amount'))!.isFreeDelivery, isTrue);
    });
  });

  group('how the amount is written', () {
    test('whole numbers drop the trailing .0 the old chip showed', () {
      expect(_deal(_store(discount: 15.0, type: 'percent'))!.amount, '15%');
      expect(_deal(_store(discount: 12.5, type: 'percent'))!.amount, '12.5%');
    });

    test('a fixed amount follows the configured currency side', () {
      expect(_deal(_store(discount: 2, type: 'amount'))!.amount, 'OMR 2');
      expect(_deal(_store(discount: 2, type: 'amount'), right: true)!.amount, '2 OMR');
    });
  });

  group('the headline in each language', () {
    test('English', () {
      expect(_deal(_store(discount: 20, type: 'percent'))!.headline, '20% OFF');
      expect(_deal(_store(freeDelivery: true))!.headline, 'Free Delivery');
    });

    test('Arabic puts the word first and does not use the "off" key, which reads as "about"', () {
      Get.locale = const Locale('ar', 'SA');
      expect(_deal(_store(discount: 20, type: 'percent'))!.headline, 'خصم 20%');
    });

    test('every language file has the key, so none falls back to the raw key name', () {
      for (final String code in ['en', 'ar', 'es', 'bn']) {
        expect(_lang(code)['amount_off'], contains('@value'), reason: '$code.json');
      }
    });
  });
}
