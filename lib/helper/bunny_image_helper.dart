import 'package:flutter/material.dart';
import 'package:sixam_mart/util/app_constants.dart';

/// Appends Bunny Optimizer query params so the CDN resizes/transcodes the
/// image at the edge instead of the app downloading it at full resolution.
///
/// Only applied to images served from our own origin (the Bunny pull zone
/// fronting [AppConstants.baseUrl]) — third-party URLs (e.g. demo/mock
/// images) don't support these params and are returned unchanged.
///
/// Widths are snapped to [_bucketPx] so devices with slightly different
/// screen/DPR combinations share the same edge-cached resized variant
/// instead of each generating its own (Optimizer bills per variant).
class BunnyImageHelper {
  BunnyImageHelper._();

  static const int _bucketPx = 100;
  static const int _quality = 80;
  static final Uri? _originUri = Uri.tryParse(AppConstants.baseUrl);

  static String resize(String url, {int? width, int? height}) {
    if (url.isEmpty || (width == null && height == null)) return url;
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || _originUri == null || uri.host != _originUri!.host) return url;

    final Map<String, String> params = Map<String, String>.from(uri.queryParameters);
    if (width != null) params['width'] = '${_snap(width)}';
    if (height != null) params['height'] = '${_snap(height)}';
    params['quality'] = '$_quality';
    params['format'] = 'auto';
    return uri.replace(queryParameters: params).toString();
  }

  /// For pinch-zoomable full-screen viewers: sizes to the physical screen
  /// width with headroom for zooming in, rather than the exact box size.
  static String screenResize(BuildContext context, String url, {double zoomFactor = 2}) {
    final int width = (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) * zoomFactor).round();
    return resize(url, width: width);
  }

  static int _snap(int px) => ((px + _bucketPx - 1) ~/ _bucketPx) * _bucketPx;
}
