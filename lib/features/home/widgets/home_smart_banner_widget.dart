import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/features/smart_banner/controllers/smart_banner_controller.dart';
import 'package:sixam_mart/features/smart_banner/domain/models/smart_banner_model.dart';
import 'package:sixam_mart/features/smart_banner/helper/smart_banner_redirect_handler.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class HomeSmartBannerWidget extends StatelessWidget {
  const HomeSmartBannerWidget({super.key});

  static const EdgeInsets _sectionPadding = EdgeInsets.fromLTRB(
    Dimensions.paddingSizeDefault,
    0,
    Dimensions.paddingSizeDefault,
    Dimensions.paddingSizeDefault,
  );

  static int _positionOrder(String? position) => position == 'top' ? 0 : 1;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SmartBannerController>(
      builder: (controller) {
        final List<SmartBanner>? allBanners = controller.smartBanners;

        if (allBanners == null) {
          return const Padding(
            padding: _sectionPadding,
            child: _PromoBannerShimmer(),
          );
        }

        if (allBanners.isEmpty) {
          return const SizedBox.shrink();
        }

        final List<SmartBanner> banners = List<SmartBanner>.from(allBanners)
          ..sort(
            (a, b) => _positionOrder(
              a.position,
            ).compareTo(_positionOrder(b.position)),
          );

        return Padding(
          padding: _sectionPadding,
          child: Column(
            children: [
              for (int i = 0; i < banners.length; i++) ...[
                _PromoBannerCard(
                  banner: banners[i],
                  onTap: () => SmartBannerRedirectHandler.handle(banners[i]),
                ),
                if (i < banners.length - 1)
                  const SizedBox(height: Dimensions.paddingSizeSmall),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PromoBannerCard extends StatelessWidget {
  final SmartBanner banner;
  final VoidCallback onTap;

  const _PromoBannerCard({required this.banner, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final String title = (banner.title ?? '').trim();
    final String subtitle = (banner.subtitle ?? '').trim();
    final String imageUrl = banner.imageFullUrl ?? '';
    final bool hasImage = imageUrl.isNotEmpty;
    final BorderRadius radius = BorderRadius.circular(Dimensions.radiusLarge);

    return Material(
      color: colors.card,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Row(
            children: [
              if (hasImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  child: ColoredBox(
                    color: colors.surfaceMuted,
                    child: CustomImage(
                      image: imageUrl,
                      height: 64,
                      width: 64,
                      fit: BoxFit.cover,
                      cacheWidth: ImageCacheHelper.pixels(context, 64),
                    ),
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty)
                      Text(
                        title,
                        style: robotoBold.copyWith(
                          color: colors.textPrimary,
                          fontSize: Dimensions.fontSizeLarge,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (title.isNotEmpty && subtitle.isNotEmpty)
                      const SizedBox(height: 4),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: robotoRegular.copyWith(
                          color: colors.textSecondary,
                          fontSize: Dimensions.fontSizeSmall,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 22,
                color: colors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoBannerShimmer extends StatelessWidget {
  const _PromoBannerShimmer();

  @override
  Widget build(BuildContext context) {
    final Color baseColor = Theme.of(
      context,
    ).disabledColor.withValues(alpha: 0.15);
    return Shimmer(
      duration: const Duration(seconds: 2),
      child: Column(
        children: [
          _shimmerCard(baseColor),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _shimmerCard(baseColor),
        ],
      ),
    );
  }

  Widget _shimmerCard(Color color) {
    return Container(
      width: double.infinity,
      height: 84,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      ),
    );
  }
}
