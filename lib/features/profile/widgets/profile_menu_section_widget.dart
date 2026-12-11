import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/features/profile/domain/constant.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class ProfileMenuSectionWidget extends StatelessWidget {
  final String titleKey;
  final List<ProfileMenuItem> items;

  const ProfileMenuSectionWidget({
    super.key,
    required this.titleKey,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final AppColors colors = context.appColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault,
        Dimensions.paddingSizeLarge,
        Dimensions.paddingSizeDefault,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(
              titleKey.tr,
              style: robotoSemiBold.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: colors.textPrimary,
              ),
            ),
          ),
          Material(
            color: colors.card,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
              side: BorderSide(color: colors.border),
            ),
            child: Column(
              children: [
                for (int index = 0; index < items.length; index++) ...[
                  _ProfileMenuTile(item: items[index]),
                  if (index != items.length - 1)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 58),
                      child: Divider(height: 1, thickness: 1, color: colors.border),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  final ProfileMenuItem item;
  const _ProfileMenuTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color textColor = item.color ?? colors.textPrimary;

    return InkWell(
      onTap: () {
        if (item.onTap != null) {
          item.onTap!();
        } else if (item.route != null && item.route!.isNotEmpty) {
          Get.toNamed(item.route!);
        }
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
                ),
                child: Image.asset(
                  item.iconAsset,
                  width: 18,
                  height: 18,
                  fit: BoxFit.contain,
                  color: textColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.titleKey.tr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: robotoMedium.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    height: 1.3,
                    color: textColor,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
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
