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

    final Text titleText = Text(
      title, maxLines: 1, overflow: TextOverflow.ellipsis,
      style: robotoBold.copyWith(
        color: fontColor ?? Theme.of(context).textTheme.bodyLarge!.color,
        fontSize: titleFontSize ?? Dimensions.fontSizeExtraLarge,
        letterSpacing: -0.2,
      ),
    );

    final Widget seeAll = (onTap != null) ? InkWell(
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
    ) : const SizedBox();

    final Widget icon = image != null ? Image.asset(image!, height: 20, width: 20) : const SizedBox();

    // A horizontal list item lays this title out with an unbounded width. Flexible
    // cannot resolve there, and the failed layout drops the whole home section.
    return LayoutBuilder(builder: (context, constraints) {
      final bool bounded = constraints.maxWidth.isFinite;
      final Widget titleRow = Row(
        mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (bounded) Flexible(child: titleText) else titleText,
          const SizedBox(width: Dimensions.paddingSizeSmall),
          icon,
        ],
      );
      return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        if (bounded) Flexible(child: titleRow) else titleRow,
        seeAll,
      ]);
    });
  }
}
