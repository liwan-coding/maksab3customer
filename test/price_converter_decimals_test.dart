import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/models/config_model.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart/helper/price_converter.dart';

/// Money follows the backend's `digit_after_decimal_point`, never a fixed 2.
///
/// Maksab prices in Omani Rial: 1 OMR = 1000 baisa, so `0.125` and `1.375` are
/// real prices and a 2-digit formatter would misprice every one of them.

class _NoService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _ConfiguredSplash extends SplashController {
  _ConfiguredSplash(this._config) : super(splashServiceInterface: _NoService());
  final ConfigModel? _config;
  @override
  ConfigModel? get configModel => _config;
}

void _useConfig({Object? digits, String symbol = 'OMR', String direction = 'left'}) {
  Get.reset();
  Get.put<SplashController>(_ConfiguredSplash(ConfigModel.fromJson(<String, dynamic>{
    'digit_after_decimal_point': digits,
    'currency_symbol': symbol,
    'currency_symbol_direction': direction,
  })));
}

String _filter(String text) => FilteringTextInputFormatter.allow(PriceConverter.amountInputPattern)
    .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text)).text;

void main() {
  tearDown(Get.reset);

  group('with the backend set to 3 decimals', () {
    setUp(() => _useConfig(digits: 3));

    test('decimals is the config value', () {
      expect(PriceConverter.decimals, 3);
    });

    test('formats baisa prices to three places', () {
      expect(PriceConverter.convertPrice(0.125), 'OMR 0.125');
      expect(PriceConverter.convertPrice(1.375), 'OMR 1.375');
      expect(PriceConverter.convertPrice(2), 'OMR 2.000');
      expect(PriceConverter.convertPrice(1234.5), 'OMR 1,234.500');
    });

    test('a right-side symbol keeps three places', () {
      _useConfig(digits: 3, symbol: 'ر.ع.', direction: 'right');
      expect(PriceConverter.convertPrice(0.125), '0.125 ر.ع.');
    });

    test('toFixed keeps the third digit', () {
      expect(PriceConverter.toFixed(1.375), 1.375);
      expect(PriceConverter.toFixed(0.125), 0.125);
    });

    test('discounts apply before formatting at three places', () {
      expect(PriceConverter.convertPrice(1.5, discount: 0.125, discountType: 'amount'), 'OMR 1.375');
      expect(PriceConverter.convertPrice(1.0, discount: 12.5, discountType: 'percent'), 'OMR 0.875');
    });

    test('amount strings for requests carry three places', () {
      expect(PriceConverter.toAmountString(0.5), '0.500');
      expect(PriceConverter.toAmountString(12.125), '12.125');
    });

    test('amount fields accept up to three decimals and no more', () {
      expect(_filter('1.375'), '1.375');
      expect(_filter('0.1259'), '0.125');
      expect(_filter('12.'), '12.');
    });
  });

  test('a numeric-string config value still parses', () {
    _useConfig(digits: '3');
    expect(PriceConverter.decimals, 3);
  });

  test('a config with 2 decimals formats to 2', () {
    _useConfig(digits: 2);
    expect(PriceConverter.convertPrice(1.375), 'OMR 1.37');
    expect(_filter('1.375'), '1.37');
  });

  test('a config without the field falls back to 3, the OMR scale', () {
    _useConfig(digits: null);
    expect(PriceConverter.decimals, PriceConverter.fallbackDecimals);
    expect(PriceConverter.fallbackDecimals, 3);
  });

  test('no SplashController registered falls back to 3 instead of throwing', () {
    Get.reset();
    expect(PriceConverter.decimals, 3);
  });
}
