import 'package:sixam_mart/util/app_constants.dart';

enum PaymentCallbackStatus { success, failed, cancelled }

/// A finished gateway redirect.
///
/// The backend sends the WebView to `/payment-success` (or fail/cancel) on
/// whatever host `APP_URL` is, then that route answers with JSON when the
/// order has no callback. The in-app success screen only opens if we notice
/// that URL, so the match is on the path, not on [AppConstants.baseUrl].
PaymentCallbackStatus? paymentCallbackStatus(String url, {required bool forSubscription}) {
  final Uri? uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasScheme) {
    return null;
  }

  final String path = _normalizedPath(uri);
  final PaymentCallbackStatus? byPath = _statusForPath(path, forSubscription: forSubscription);
  if (byPath != null) {
    return byPath;
  }

  // `flag` is only ours when it comes back to this app. A gateway page can
  // carry the same query without being the end of checkout.
  if (!_isAppHost(uri)) {
    return null;
  }
  return switch (uri.queryParameters['flag']?.toLowerCase()) {
    'success' => PaymentCallbackStatus.success,
    'fail' => PaymentCallbackStatus.failed,
    'cancel' => PaymentCallbackStatus.cancelled,
    _ => null,
  };
}

String _normalizedPath(Uri uri) {
  String path = uri.path;
  if (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return path;
}

PaymentCallbackStatus? _statusForPath(String path, {required bool forSubscription}) {
  const Map<String, PaymentCallbackStatus> payment = <String, PaymentCallbackStatus>{
    'payment-success': PaymentCallbackStatus.success,
    'payment-fail': PaymentCallbackStatus.failed,
    'payment-cancel': PaymentCallbackStatus.cancelled,
  };
  const Map<String, PaymentCallbackStatus> subscription = <String, PaymentCallbackStatus>{
    'subscription-success': PaymentCallbackStatus.success,
    'subscription-fail': PaymentCallbackStatus.failed,
    'subscription-cancel': PaymentCallbackStatus.cancelled,
  };
  // With no callback saved, every gateway — including a store subscription —
  // is sent to the payment-* routes. Subscription routes stay recognized too.
  final Map<String, PaymentCallbackStatus> names = forSubscription
      ? <String, PaymentCallbackStatus>{...subscription, ...payment}
      : payment;

  for (final MapEntry<String, PaymentCallbackStatus> entry in names.entries) {
    if (path == '/${entry.key}' || path.endsWith('/${entry.key}')) {
      return entry.value;
    }
  }
  return null;
}

bool _isAppHost(Uri uri) {
  final Uri? base = Uri.tryParse(AppConstants.baseUrl);
  if (base == null || base.host.isEmpty || uri.host.isEmpty) {
    return false;
  }
  String bare(String host) => host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  return bare(uri.host) == bare(base.host);
}
