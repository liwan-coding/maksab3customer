import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sixam_mart/helper/bunny_image_helper.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/images.dart';

class CustomImage extends StatelessWidget {
  final String image;
  final double? height;
  final double? width;
  final BoxFit? fit;
  final bool isNotification;
  final String placeholder;
  final bool isHovered;
  final Color? color;
  final int? cacheWidth;
  final int? cacheHeight;
  const CustomImage({super.key,
    required this.image, this.height, this.width, this.fit = BoxFit.cover, this.isNotification = false,
    this.placeholder = '', this.isHovered = false, this.color, this.cacheWidth, this.cacheHeight,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasAxisHint = cacheWidth != null || cacheHeight != null;
    int? decodeWidth = cacheWidth;
    int? decodeHeight = cacheHeight;
    if (!hasAxisHint) {
      final int? boxWidth = ImageCacheHelper.pixels(context, width);
      final int? boxHeight = ImageCacheHelper.pixels(context, height);
      if (fit == BoxFit.fill) {
        // fill really is width x height, so an exact resize matches what's painted.
        decodeWidth = boxWidth;
        decodeHeight = boxHeight;
      } else if (boxWidth == null && boxHeight == null) {
        // Size unknown (e.g. a banner filling its parent): the screen width is an
        // upper bound. The old 100x100 fallback made full-width images blurry.
        decodeWidth = ImageCacheHelper.widthPixels(context, null);
      } else if (boxWidth != null && (boxHeight == null || boxWidth >= boxHeight)) {
        // One axis only, so the decoder keeps the photo's aspect ratio: with both,
        // ResizeImage resizes to exactly w x h and stretches it like BoxFit.fill.
        // The box's longer side keeps BoxFit.cover from upscaling in most cases.
        decodeWidth = boxWidth;
      } else {
        decodeHeight = boxHeight;
      }
    }
    // Ask Bunny Optimizer to serve the already-resized bytes instead of downloading
    // the original and discarding most of it at decode time.
    final String optimizedUrl = BunnyImageHelper.resize(image, width: decodeWidth, height: decodeHeight);
    return AnimatedScale(
      scale: isHovered ? 1.1 : 1.0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: CachedNetworkImage(
        color: color,
        imageUrl: kIsWeb ? '${AppConstants.baseUrl}/image-proxy?url=$optimizedUrl' : optimizedUrl, height: height, width: width, fit: fit,
        memCacheWidth: decodeWidth, memCacheHeight: decodeHeight,
        placeholder: (context, url) => Image.asset(
          placeholder.isNotEmpty ? placeholder : (isNotification ? Images.notificationPlaceholder : Images.placeholder),
          height: height, width: width, fit: BoxFit.cover, color: color,
          cacheWidth: decodeWidth, cacheHeight: decodeHeight,
        ),
        errorWidget: (context, url, error) => Image.asset(
          placeholder.isNotEmpty ? placeholder : (isNotification ? Images.notificationPlaceholder : Images.placeholder),
          height: height, width: width, fit: BoxFit.cover, color: color,
          cacheWidth: decodeWidth, cacheHeight: decodeHeight,
        ),
      ),
    );
  }
}
