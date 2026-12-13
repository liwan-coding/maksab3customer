import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart/helper/payment_callback_url.dart';

void main() {
  group('paymentCallbackStatus for an order', () {
    test('recognises the success route on another host, scheme, or with a token', () {
      const List<String> urls = <String>[
        'https://v3.maksab.om/payment-success',
        'https://v3.maksab.om/payment-success?token=abc',
        'http://v3.maksab.om/payment-success?token=abc',
        'https://www.v3.maksab.om/payment-success',
        'https://maksab.om/payment-success?token=abc',
        'https://v3.maksab.om/index.php/payment-success?token=1',
        'https://v3.maksab.om/payment-success/',
      ];
      for (final String url in urls) {
        expect(paymentCallbackStatus(url, forSubscription: false), PaymentCallbackStatus.success, reason: url);
      }
    });

    test('recognises fail and cancel', () {
      expect(paymentCallbackStatus('https://pay.example/payment-fail', forSubscription: false), PaymentCallbackStatus.failed);
      expect(paymentCallbackStatus('https://pay.example/payment-cancel?token=1', forSubscription: false), PaymentCallbackStatus.cancelled);
    });

    test('ignores the gateway and the checkout page', () {
      expect(paymentCallbackStatus('https://checkout.thawani.om/pay/sess?key=pk', forSubscription: false), isNull);
      expect(paymentCallbackStatus('https://v3.maksab.om/payment-mobile?order_id=1&payment_method=thawani', forSubscription: false), isNull);
      expect(paymentCallbackStatus('https://v3.maksab.om/payment/thawani/callback?payment_id=6f1c', forSubscription: false), isNull);
      expect(paymentCallbackStatus('https://v3.maksab.om/payment-successful', forSubscription: false), isNull);
      expect(paymentCallbackStatus('https://checkout.thawani.om/pay/x?flag=success', forSubscription: false), isNull);
    });

    test('a flag on this app host is the return from the gateway', () {
      expect(
        paymentCallbackStatus('https://v3.maksab.om/payment-return?flag=success&&token=abc', forSubscription: false),
        PaymentCallbackStatus.success,
      );
      expect(
        paymentCallbackStatus('https://www.v3.maksab.om/payment-return?flag=fail', forSubscription: false),
        PaymentCallbackStatus.failed,
      );
    });

    test('a subscription path is not an order result', () {
      expect(paymentCallbackStatus('https://v3.maksab.om/subscription-success', forSubscription: false), isNull);
    });
  });

  group('paymentCallbackStatus for a subscription', () {
    test('accepts the subscription routes and the payment routes the backend actually sends', () {
      expect(paymentCallbackStatus('https://shop.example/subscription-success', forSubscription: true), PaymentCallbackStatus.success);
      expect(paymentCallbackStatus('https://other.example/payment-success?token=1', forSubscription: true), PaymentCallbackStatus.success);
      expect(paymentCallbackStatus('https://other.example/subscription-cancel', forSubscription: true), PaymentCallbackStatus.cancelled);
    });
  });
}
