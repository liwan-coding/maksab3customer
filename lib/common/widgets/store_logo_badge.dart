import 'package:flutter/material.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/util/styles.dart';

/// Restaurant mark: a white plate with a soft corner so square logos stay
/// intact, lifted just enough to read on both the cover and the card.
class StoreLogoBadge extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double size;

  const StoreLogoBadge({super.key, this.imageUrl, this.name, this.size = 48});

  static const double _inset = 2.5;

  @override
  Widget build(BuildContext context) {
    final double inner = size - _inset * 2;
    final double radius = size * 0.30;
    final String url = (imageUrl ?? '').trim();
    final int? decode = ImageCacheHelper.pixels(context, inner);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(_inset),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFE6E8EC)),
        boxShadow: const [
          BoxShadow(color: Color(0x24101828), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((radius - _inset).clamp(0, radius)),
        child: url.isEmpty
            ? _LogoFallback(name: name, size: inner)
            : CustomImage(
                image: url,
                width: inner,
                height: inner,
                fit: BoxFit.cover,
                cacheWidth: decode,
              ),
      ),
    );
  }
}

class _LogoFallback extends StatelessWidget {
  final String? name;
  final double size;

  const _LogoFallback({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final String letter = _initial(name);
    return ColoredBox(
      color: const Color(0xFFF3F4F6),
      child: Center(
        child: letter.isEmpty
            ? Icon(Icons.storefront_rounded, size: size * 0.46, color: const Color(0xFF9CA3AF))
            : Text(
                letter,
                style: robotoBold.copyWith(fontSize: size * 0.40, color: const Color(0xFF16181D), height: 1),
              ),
      ),
    );
  }
}

String _initial(String? name) {
  final String trimmed = (name ?? '').trim();
  if (trimmed.isEmpty) return '';
  return String.fromCharCode(trimmed.runes.first).toUpperCase();
}
