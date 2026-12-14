import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/widgets/confirmation_bottom_sheet.dart';
import 'package:sixam_mart/common/widgets/custom_asset_image_widget.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/common/widgets/custom_ink_well.dart';
import 'package:sixam_mart/features/cart/controllers/cart_controller.dart';
import 'package:sixam_mart/features/cart/widgets/bogo_bundle_cart_tile.dart';
import 'package:sixam_mart/features/cart/widgets/bundle_cart_tile.dart';
import 'package:sixam_mart/features/cart/domain/models/cart_model.dart';
import 'package:sixam_mart/features/item/domain/models/item_model.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/common/widgets/item_new_bottom_sheet.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/helper/price_converter.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';

void _confirmRemoveCartItem({required int cartIndex, required Item? item}) {
  ConfirmationBottomSheet.show(
    icon: Images.warning,
    description: 'are_you_sure_to_remove_this_item'.tr,
    onYesPressed: () {
      Get.back();
      Get.find<CartController>().removeFromCart(cartIndex, item: item);
    },
  );
}

class CartItemWidget extends StatefulWidget {
  static const double thumbExtent = 72;

  final CartModel cart;
  final int cartIndex;
  final List<AddOns> addOns;
  final bool isAvailable;
  const CartItemWidget({super.key, required this.cart, required this.cartIndex, required this.isAvailable, required this.addOns});

  @override
  State<CartItemWidget> createState() => _CartItemWidgetState();
}

class _CartItemWidgetState extends State<CartItemWidget> {

  bool showAddonsVariations = false;

  @override
  Widget build(BuildContext context) {
    if(widget.cart.isBogoBundle) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: BogoBundleCartTile(cart: widget.cart, cartIndex: widget.cartIndex, isAvailable: widget.isAvailable),
      );
    }

    if(widget.cart.isBundle) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: BundleCartTile(cart: widget.cart, cartIndex: widget.cartIndex, isAvailable: widget.isAvailable),
      );
    }

    double? startingPrice = _calculatePrice(item: widget.cart.item);
    double? endingPrice = _calculatePrice(item: widget.cart.item, isStartingPrice: false);
    String? variationText = _setupVariationText(cart: widget.cart).$1;
    String addOnText = _setupAddonsText(cart: widget.cart) ?? '';


    double? discount = widget.cart.item!.discount;
    String? discountType = widget.cart.item!.discountType;
    String genericName = '';

    if(widget.cart.item!.genericName != null && widget.cart.item!.genericName!.isNotEmpty) {
      for (String name in widget.cart.item!.genericName!) {
        genericName += name;
      }
    }

    final Color textColor = Theme.of(context).textTheme.bodyLarge!.color!;
    final Color secondary = context.appColors.textSecondary;

    return Slidable(
        key: ValueKey('${widget.cart.id}_${widget.cart.item?.id}'),
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          extentRatio: 0.22,
          children: [
            SlidableAction(
              onPressed: (context) {
                _confirmRemoveCartItem(cartIndex: widget.cartIndex, item: widget.cart.item);
              },
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
              icon: CupertinoIcons.delete,
            ),
          ],
        ),
        child: ColoredBox(
          color: showAddonsVariations
              ? context.appColors.surfaceMuted
              : Theme.of(context).cardColor,
          child: CustomInkWell(
            onTap: () {
              ResponsiveHelper.isMobile(context)
                  ? showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (con) => ItemNewBottomSheet(itemId: widget.cart.item!.id!, cartIndex: widget.cartIndex, cart: widget.cart),
                    )
                  : showDialog(
                      context: context,
                      builder: (con) => Dialog(
                        child: ItemNewBottomSheet(itemId: widget.cart.item!.id!, cartIndex: widget.cartIndex, cart: widget.cart),
                      ),
                    );
            },
            radius: Dimensions.radiusDefault,
            padding: const EdgeInsets.symmetric(
              vertical: Dimensions.paddingSizeSmall,
              horizontal: Dimensions.paddingSizeDefault,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  _CartItemThumb(
                    imageUrl: '${widget.cart.item!.imageFullUrl}',
                    isAvailable: widget.isAvailable,
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Expanded(
                          child: Text(
                            widget.cart.item!.name!,
                            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor, height: 1.25),
                            maxLines: 2, overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                        ((Get.find<SplashController>().configModel!.moduleConfig!.module!.unit!
                                && widget.cart.item!.unitType != null
                                && !Get.find<SplashController>().getModuleConfig(widget.cart.item!.moduleType).newVariation!)
                            || (Get.find<SplashController>().configModel!.moduleConfig!.module!.vegNonVeg!
                                && Get.find<SplashController>().configModel!.toggleVegNonVeg!))
                            ? !Get.find<SplashController>().configModel!.moduleConfig!.module!.unit!
                                ? CustomAssetImageWidget(
                                    widget.cart.item!.veg == 0 ? Images.nonVegImage : Images.vegImage,
                                    height: 11, width: 11,
                                  )
                                : Container(
                                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: Dimensions.paddingSizeExtraSmall),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                                    ),
                                    child: Text(
                                      widget.cart.item!.unitType ?? '',
                                      style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeOverSmall, color: Theme.of(context).primaryColor),
                                    ),
                                  )
                            : const SizedBox(),
                        if (widget.cart.item!.isStoreHalalActive! && widget.cart.item!.isHalalItem!) ...[
                          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                          const CustomAssetImageWidget(Images.halalTag, height: 13, width: 13),
                        ],
                      ]),
                      if (genericName.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            genericName,
                            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondary),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                        Text(
                          '${PriceConverter.convertPrice(startingPrice, discount: discount, discountType: discountType)}'
                              '${endingPrice != null ? ' - ${PriceConverter.convertPrice(endingPrice, discount: discount, discountType: discountType)}' : ''}',
                          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor),
                          textDirection: TextDirection.ltr,
                        ),
                        if (discount! > 0) ...[
                          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                          Text(
                            '${PriceConverter.convertPrice(startingPrice)}'
                                '${endingPrice != null ? ' - ${PriceConverter.convertPrice(endingPrice)}' : ''}',
                            textDirection: TextDirection.ltr,
                            style: robotoRegular.copyWith(
                              color: secondary,
                              decoration: TextDecoration.lineThrough,
                              fontSize: Dimensions.fontSizeSmall,
                            ),
                          ),
                        ],
                      ]),
                      if (!widget.isAvailable)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'not_available_now_break'.tr.replaceAll('\n', ' '),
                            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (widget.cart.item!.isPrescriptionRequired!)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '* ${'prescription_required'.tr}',
                            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  GetBuilder<CartController>(
                    builder: (cartController) => _CartItemQuantityPill(
                      cart: widget.cart,
                      cartIndex: widget.cartIndex,
                    ),
                  ),
                ]),

                if (addOnText.isNotEmpty || variationText!.isNotEmpty)
                  InkWell(
                    onTap: () => setState(() => showAddonsVariations = !showAddonsVariations),
                    child: Padding(
                      padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                      child: Row(children: [
                        if (!showAddonsVariations)
                          Expanded(
                            child: Text(
                              _buildToggleText(variationText, addOnText),
                              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondary),
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else const Spacer(),
                        if ((addOnText.isNotEmpty && variationText!.isNotEmpty) || addOnText.length > 40 || variationText!.length > 40) ...[
                          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                          Icon(
                            showAddonsVariations ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: showAddonsVariations ? Theme.of(context).primaryColor : secondary,
                          ),
                        ],
                      ]),
                    ),
                  ),

                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: showAddonsVariations
                      ? Padding(
                          padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                          child: Column(children: [
                            if (addOnText.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${'addons'.tr}: ', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor)),
                                  Flexible(child: Text(addOnText, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondary))),
                                ]),
                              ),
                            if (variationText!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${'variations'.tr}: ', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor)),
                                  Flexible(child: Text(variationText, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondary))),
                                ]),
                              ),
                          ]),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
    );
  }

  String _buildToggleText(String? variationText, String addOnText) {
    final List<String> parts = [];
    if (variationText != null && variationText.isNotEmpty) parts.add(variationText);
    if (addOnText.isNotEmpty) parts.add('${'addons'.tr}: $addOnText');
    return parts.join(' ; ');
  }

  double? _calculatePrice({required Item? item, bool isStartingPrice = true}) {
    double? startingPrice;
    double? endingPrice;
    bool newVariation = Get.find<SplashController>().getModuleConfig(item!.moduleType).newVariation ?? false;

    if(item.variations!.isNotEmpty && !newVariation) {
      List<double?> priceList = [];
      for (var variation in item.variations!) {
        priceList.add(variation.price);
      }
      priceList.sort((a, b) => a!.compareTo(b!));
      startingPrice = priceList[0];
      if(priceList[0]! < priceList[priceList.length-1]!) {
        endingPrice = priceList[priceList.length-1];
      }
    }else {
      startingPrice = item.price;
    }
    if(isStartingPrice) {
      return startingPrice;
    } else {
      return endingPrice;
    }
  }

  (String?, int) _setupVariationText({required CartModel cart}) {
    String? variationText = '';
    int count = 0;

    if(Get.find<SplashController>().getModuleConfig(cart.item!.moduleType).newVariation!) {
      if(cart.foodVariations!.isNotEmpty) {
        for(int index=0; index<cart.foodVariations!.length; index++) {
          if(cart.foodVariations![index].contains(true)) {
            variationText = '${variationText!}${variationText.isNotEmpty ? ', ' : ''}${cart.item!.foodVariations![index].name} (';
            for(int i=0; i<cart.foodVariations![index].length; i++) {
              if(cart.foodVariations![index][i]!) {
                variationText = '${variationText!}${variationText.endsWith('(') ? '' : ', '}${cart.item!.foodVariations![index].variationValues![i].level}';
                count++;
              }
            }
            variationText = '${variationText!})';
          }
        }
      }
    }else {
      if(cart.variation!.isNotEmpty) {
        List<String> variationTypes = cart.variation![0].type!.split('-');
        if(variationTypes.length == cart.item!.choiceOptions!.length) {
          int index0 = 0;
          for (var choice in cart.item!.choiceOptions!) {
            variationText = '${variationText!}${(index0 == 0) ? '' : ',  '}${choice.title} - ${variationTypes[index0]}';
            index0 = index0 + 1;
            count++;
          }
        }else {
          variationText = cart.item!.variations![0].type;
        }
      }
    }
    return (variationText, count);
  }

  String? _setupAddonsText({required CartModel cart}) {
    String addOnText = '';
    int index0 = 0;
    List<int?> ids = [];
    List<int?> qtys = [];
    for (var addOn in cart.addOnIds ?? const <AddOn>[]) {
      ids.add(addOn.id);
      qtys.add(addOn.quantity);
    }
    for (var addOn in cart.item?.addOns ?? const <AddOns>[]) {
      if (ids.contains(addOn.id)) {
        addOnText = '$addOnText${(index0 == 0) ? '' : ',  '}${addOn.name} (${qtys[index0]})';
        index0 = index0 + 1;
      }
    }
    return addOnText;
  }
}

class _CartItemThumb extends StatelessWidget {
  final String imageUrl;
  final bool isAvailable;

  const _CartItemThumb({required this.imageUrl, required this.isAvailable});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        child: CustomImage(
          image: imageUrl,
          height: CartItemWidget.thumbExtent,
          width: CartItemWidget.thumbExtent,
          fit: BoxFit.cover,
          cacheHeight: ImageCacheHelper.pixels(context, CartItemWidget.thumbExtent),
        ),
      ),
      if (!isAvailable)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              color: Colors.black.withValues(alpha: 0.45),
            ),
          ),
        ),
    ]);
  }
}

class _CartItemQuantityPill extends StatelessWidget {
  final CartModel cart;
  final int cartIndex;
  const _CartItemQuantityPill({required this.cart, required this.cartIndex});

  void _change(bool increment) {
    HapticFeedback.selectionClick();
    final CartController cartController = Get.find<CartController>();
    if (!increment && cart.quantity! <= 1) {
      _confirmRemoveCartItem(cartIndex: cartIndex, item: cart.item);
      return;
    }
    if (increment) {
      cartController.forcefullySetModule(cartController.cartModuleId!);
    }
    cartController.changeQuantity(increment, cartIndex, cart.stock, cart.quantityLimit);
  }

  @override
  Widget build(BuildContext context) {
    final Color textColor = Theme.of(context).textTheme.bodyLarge!.color!;
    final bool removing = cart.quantity! <= 1;

    return Container(
      decoration: BoxDecoration(
        color: context.appColors.surfaceMuted,
        borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _StepperTap(
          onTap: () => _change(false),
          child: removing
              ? Image.asset(Images.delete, width: 18, height: 18, color: textColor)
              : Icon(Icons.remove_rounded, size: 18, color: textColor),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 20),
          child: Text(
            cart.quantity.toString(),
            textAlign: TextAlign.center,
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor),
          ),
        ),
        _StepperTap(
          onTap: () => _change(true),
          child: Icon(Icons.add_rounded, size: 18, color: textColor),
        ),
      ]),
    );
  }
}

class _StepperTap extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _StepperTap({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
      child: SizedBox(
        width: 40,
        height: 44,
        child: Center(child: child),
      ),
    );
  }
}
