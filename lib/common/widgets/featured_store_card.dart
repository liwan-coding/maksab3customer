import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_utils/src/extensions/internacionalization.dart';
import 'package:sixam_mart/common/widgets/add_favourite_view.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/common/widgets/custom_ink_well.dart';
import 'package:sixam_mart/common/widgets/store_logo_badge.dart';
import 'package:sixam_mart/common/widgets/not_available_widget.dart';
import 'package:sixam_mart/features/category/controllers/category_controller.dart';
import 'package:sixam_mart/common/widgets/offer_card_widget.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

import 'package:sixam_mart/features/store/domain/models/store_model.dart';

class FeaturedStoreCard extends StatelessWidget {
  final Store data;
  final double? width;
  final double imageHeight;
  final bool isQuick;
  final GestureTapCallback? onTap;
  final bool? isFeatured;
  /// Overlapping restaurant mark on the cover. Used on the restaurants home.
  final bool showLogo;
  const FeaturedStoreCard({super.key, required this.data, this.width, this.imageHeight = 150.0, required this.isQuick, this.onTap, this.isFeatured = false, this.showLogo = false});

  @override
  Widget build(BuildContext context) {

    final StoreDeal? deal = StoreDeal.of(data,
      currencySymbol: Get.find<SplashController>().configModel!.currencySymbol!,
      isCurrencyRight: Get.find<SplashController>().configModel!.currencySymbolDirection == 'right',
    );
    // The photo already says "free delivery" when that is the headline deal,
    // so the chip below is only for when a discount took the photo.
    final bool showFreeDeliveryChip = (data.freeDelivery ?? false) && !(deal?.isFreeDelivery ?? false);
    final bool showOfferChips = showFreeDeliveryChip || data.offerLabel != null;
    final double logoSize = showLogo ? (imageHeight * 0.32).clamp(42.0, 52.0) : 0;
    // Drops onto the name line, and stops short of the rating row under it.
    final double logoHang = (logoSize * 0.36).clamp(16.0, 20.0);

    return CustomInkWell(
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _TopPickImageHeader(
                  data: data,
                  deal: deal,
                  imageHeight: imageHeight,
                  favoriteButtonSize: 22,
                  favoriteIconSize: 13,
                  isQuick: isQuick,
                  logoReserve: showLogo ? _kStoreLogoInset + logoSize + _kStoreLogoGap : 0,
                ),
                if (showLogo)
                  PositionedDirectional(
                    start: _kStoreLogoInset,
                    bottom: -logoHang,
                    child: StoreLogoBadge(
                      imageUrl: data.logoFullUrl,
                      name: data.name,
                      size: logoSize,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: showLogo
                  ? EdgeInsetsDirectional.only(start: _kStoreLogoInset + logoSize + _kStoreLogoGap, end: Dimensions.paddingSizeExtraSmall, top: 2, bottom: Dimensions.paddingSizeSmall)
                  : const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall, vertical: Dimensions.paddingSizeSmall),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      data.verifiedSeller == 1 ? Image.asset(Images.verifiedBadge2, width: 16, height: 16) : const SizedBox.shrink(),
                      SizedBox(width: data.verifiedSeller == 1 ? 5 : 0),
                      Flexible(
                        child: Text(
                          data.name ?? '',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                  _TopPickMetaRow(
                    data: data,
                    rating: data.avgRating ?? 0,
                    reviewCount: data.ratingCount ?? data.reviewsCount ?? 0,
                  ),

                  if (!isFeatured! && ((data.categoryIds?.isNotEmpty ?? false) || (data.categoryNames?.isNotEmpty ?? false))) ...[
                    const SizedBox(height: 3),
                    _CategoryTagsRow(categoryIds: data.categoryIds ?? const <int>[], categoryNames: data.categoryNames),
                  ],

                  if (showOfferChips) ...[
                    const SizedBox(height: Dimensions.paddingSizeExtraSmall + 1),
                    Wrap(spacing: Dimensions.paddingSizeExtraSmall, runSpacing: Dimensions.paddingSizeExtraSmall, children: [
                      if(showFreeDeliveryChip)
                        OfferCardWidget(label: 'free_delivery'.tr, iconData: Icons.directions_bike_outlined),
                      if(data.offerLabel != null)
                        OfferCardWidget(label: data.offerLabel! ,iconData: Icons.discount),
                    ]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const double _kStoreLogoInset = 14;
const double _kStoreLogoGap = 8;

/// The headline deal printed on a store's photo: its discount, or free
/// delivery when the store has no discount. Mirrors the conditions the card
/// used for its first offer chip, so the same stores get the same deal.
@immutable
class StoreDeal {
  /// "20%", "OMR 2.5", "2.5 OMR". Null for free delivery.
  final String? amount;
  final bool isFreeDelivery;

  const StoreDeal._({this.amount, this.isFreeDelivery = false});

  static StoreDeal? of(Store data, {required String currencySymbol, required bool isCurrencyRight}) {
    final double discount = data.discount?.discount ?? 0;
    final bool isPercent = data.discount?.discountType == 'percent';

    if (data.discount != null && discount != 0.0) {
      // The old chip read "free delivery" for a non-positive discount; keep that.
      if (discount < 0) return const StoreDeal._(isFreeDelivery: true);
      final String value = discount == discount.roundToDouble() ? discount.toStringAsFixed(0) : discount.toString();
      final String amount = isPercent ? '$value%' : isCurrencyRight ? '$value $currencySymbol' : '$currencySymbol $value';
      return StoreDeal._(amount: amount);
    }
    if (data.freeDelivery ?? false) return const StoreDeal._(isFreeDelivery: true);
    return null;
  }

  String get headline => isFreeDelivery ? 'free_delivery'.tr : 'amount_off'.trParams({'value': amount!});
}

class _TopPickImageHeader extends StatelessWidget {
  final Store data;
  final StoreDeal? deal;
  final double imageHeight;
  final double favoriteButtonSize;
  final double favoriteIconSize;
  final bool isQuick;
  /// Start offset that keeps the deal headline clear of the logo. 0 hides nothing.
  final double logoReserve;

  const _TopPickImageHeader({
    required this.data, this.deal, required this.imageHeight, required this.favoriteButtonSize, required this.favoriteIconSize, required this.isQuick, this.logoReserve = 0,
  });

  @override
  Widget build(BuildContext context) {
    bool isAvailable = data.open == 1 && data.active!;

    return SizedBox(
      height: imageHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                child: CustomImage(image: data.coverPhotoFullUrl ?? '', fit: BoxFit.cover,
                  // Width only. Passing both axes makes the decoder stretch the
                  // photo to the card, so the cover looks squashed.
                  cacheWidth: ImageCacheHelper.pixels(context, constraints.maxWidth),
                ),
              );
            }),
          ),

          if(deal != null) ...[
            Positioned(
              left: 0, right: 0, bottom: 0, height: imageHeight * 0.55,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Dimensions.radiusLarge)),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter, end: Alignment.topCenter,
                      colors: [Colors.black.withValues(alpha: 0.75), Colors.black.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            // Stays clear of the logo (start) and the AD tag (end).
            logoReserve > 0
                ? PositionedDirectional(
                    start: logoReserve,
                    end: data.ad == 1 ? 44 : Dimensions.paddingSizeSmall,
                    bottom: Dimensions.paddingSizeSmall - 2,
                    child: _dealHeadline(deal!, alignStart: true),
                  )
                : Positioned(
                    left: Dimensions.paddingSizeSmall,
                    right: data.ad == 1 ? 44 : Dimensions.paddingSizeSmall,
                    bottom: Dimensions.paddingSizeSmall - 2,
                    child: _dealHeadline(deal!, alignStart: false),
                  ),
          ],

          isAvailable
              ? const Positioned(top: 0, right: 0, left: 0, bottom: 0, child: SizedBox())
              : NotAvailableWidget(isStore: true, store: data, fontSize: Dimensions.fontSizeExtraSmall, isAllSideRound: true, radius: Dimensions.radiusLarge,),

          AddFavouriteView(
            top: Dimensions.paddingSizeSmall, right: Dimensions.paddingSizeSmall,
            item: null, storeId: data.id,
          ),

          Positioned(
            left: Dimensions.paddingSizeSmall,
            top: Dimensions.paddingSizeSmall,
            child: Row(spacing: Dimensions.paddingSizeExtraSmall,
              children: [
                if(data.isNew ?? false) Container(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                  decoration: const BoxDecoration(
                    color: Color(0xffEFB135),
                    borderRadius: BorderRadius.all(Radius.circular(Dimensions.radiusDefault)),
                  ),
                  child: Text("new".tr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),),
                ),

                if(data.proDiscount != null) Container(
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withAlpha(200),
                    borderRadius: const BorderRadius.all(Radius.circular(Dimensions.radiusDefault)),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(Dimensions.radiusDefault)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.red, size: 12,),
                            Text("pro".tr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: const Color(0xffAA4949)),)
                          ],
                        ),
                      ),

                      const SizedBox(width: Dimensions.paddingSizeExtraSmall,),
                      Text('-${data.proDiscount?.discount ?? '0.0'}%', textDirection: TextDirection.ltr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Colors.white),)
                    ],
                  ),
                ),

              ],
            ),
          ),

          if(data.ad == 1 && logoReserve > 0) PositionedDirectional(
            end: Dimensions.paddingSizeSmall,
            bottom: Dimensions.paddingSizeSmall,
            child: _storeAdTag(),
          ) else if(data.ad == 1) Positioned(
            right: Dimensions.paddingSizeSmall,
            bottom: Dimensions.paddingSizeSmall,
            child: _storeAdTag(),
          ),

        ],
      ),
    );
  }
}

Widget _storeAdTag() {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      color: Colors.black.withAlpha(100),
    ),
    child: Text("AD", style: robotoBold.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeSmall)),
  );
}

Widget _dealHeadline(StoreDeal deal, {required bool alignStart}) {
  return Text(
    deal.headline.toUpperCase(),
    key: const ValueKey('store-card-deal'),
    maxLines: 1, overflow: TextOverflow.ellipsis,
    textAlign: alignStart ? TextAlign.start : TextAlign.left,
    style: robotoBlack.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: Colors.white, letterSpacing: -0.3, height: 1.1),
  );
}

class _TopPickRating extends StatelessWidget {
  final double rating;
  final int reviewCount;

  const _TopPickRating({required this.rating, required this.reviewCount,});

  @override
  Widget build(BuildContext context) {
    if(rating == 0) return const SizedBox.shrink();
    return Row(
      key: const ValueKey('store-card-rating'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: context.appColors.rating,
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.star_rounded, size: 12, color: Colors.white),
            const SizedBox(width: 2),
            Text(
              rating.toStringAsFixed(1),
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),
            ),
          ]),
        ),
        const SizedBox(width: 3),
        Text(
          '($reviewCount)',
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor,),
        ),
      ],
    );
  }
}

/// Rating pill, then delivery time and distance, separated by dots. Each part
/// is left out when its data is missing, as before.
class _TopPickMetaRow extends StatelessWidget {
  final Store data;
  final double rating;
  final int reviewCount;

  const _TopPickMetaRow({required this.data, required this.rating, required this.reviewCount});

  @override
  Widget build(BuildContext context) {
    final String timeText = (data.deliveryTime ?? '').trim();
    final double? meters = data.distance ?? (data.distanceKm != null ? data.distanceKm! * 1000 : null);
    final String? distLabel = data.distanceLabel ?? (meters != null ? formatDistance(meters) : null);
    final List<String> parts = [
      if (timeText.isNotEmpty) timeText,
      if (distLabel != null && distLabel.trim().isNotEmpty) distLabel.trim(),
    ];
    final bool hasRating = rating != 0;
    if (!hasRating && parts.isEmpty) return const SizedBox.shrink();

    final TextStyle style = robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge?.color);
    final List<Widget> children = [];
    if (hasRating) children.add(_TopPickRating(rating: rating, reviewCount: reviewCount));
    for (final String part in parts) {
      if (children.isNotEmpty) children.add(const _MetaDot());
      children.add(Flexible(child: Text(part, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)));
    }
    return Row(children: children);
  }
}

class _MetaDot extends StatelessWidget {
  const _MetaDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3, height: 3,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(color: Theme.of(context).hintColor, shape: BoxShape.circle),
    );
  }
}

class _CategoryTagsRow extends StatelessWidget {
  final List<int> categoryIds;
  final List<String>? categoryNames;
  const _CategoryTagsRow({required this.categoryIds, this.categoryNames});

  @override
  Widget build(BuildContext context) {
    List<String> names = categoryNames?.where((n) => n.isNotEmpty).toList() ?? const <String>[];
    if (names.isEmpty) {
      if (!Get.isRegistered<CategoryController>()) return const SizedBox.shrink();
      final CategoryController cc = Get.find<CategoryController>();
      names = categoryIds
          .map((id) => cc.getCategoryNameById(id) ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
    }
    if (names.isEmpty) return const SizedBox.shrink();
    return Text(
      names.join(', '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: robotoRegular.copyWith(
        fontSize: Dimensions.fontSizeSmall,
        color: Theme.of(context).disabledColor,
      ),
    );
  }
}

String getCategoryListAsString(List<int> ids){
  String res = '';
  ids.map((id){
    res += (' ${Get.find<CategoryController>().getCategoryNameById(id)}');
  }).toList();
  return res;
}

String formatDistance(double distanceInMeters) {
  if (distanceInMeters < 1000) {
    return '${distanceInMeters.toStringAsFixed(0)} m';
  } else {
    double km = distanceInMeters / 1000;
    return '${km.toStringAsFixed(1)} km';
  }
}