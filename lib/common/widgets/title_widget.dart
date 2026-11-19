import 'package:get/get.dart';
import 'package:sixam_mart/features/language/controllers/language_controller.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';
import 'package:flutter/material.dart';

class TitleWidget extends StatelessWidget {
  final String title;
  final Function? onTap;
  final String? image;
  final double? titleFontSize;
  final double? seeAllFontSize;
  final bool seeAllUnderline;
  final Color? fontColor;
  const TitleWidget({super.key, required this.title, this.onTap, this.image, this.titleFontSize, this.seeAllFontSize, this.seeAllUnderline=false, this.fontColor});

  @override
  Widget build(BuildContext context) {

    final bool ltr = Get.find<LocalizationController>().isLtr;
    final Color seeAllColor = Theme.of(context).primaryColor;

    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(
        child: Row(children: [
          Flexible(
            child: Text(
              title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoBold.copyWith(
                color: fontColor ?? Theme.of(context).textTheme.bodyLarge!.color,
                fontSize: titleFontSize ?? Dimensions.fontSizeExtraLarge,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          image != null ? Image.asset(image!, height: 20, width: 20) : const SizedBox(),
        ]),
      ),
      (onTap != null) ? InkWell(
        onTap: onTap as void Function()?,
        child: Padding(
          padding: EdgeInsets.fromLTRB(ltr ? 10 : 0, 5, ltr ? 0 : 10, 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(
              'see_all'.tr,
              style: robotoBold.copyWith(fontSize: (seeAllFontSize ?? Dimensions.fontSizeSmall), color: seeAllColor, decoration: seeAllUnderline ? TextDecoration.underline : TextDecoration.none),
            ),
            Icon(Icons.chevron_right_rounded, size: (seeAllFontSize ?? Dimensions.fontSizeSmall) + 4, color: seeAllColor),
          ]),
        ),
      ) : const SizedBox(),
    ]);
  }
}
