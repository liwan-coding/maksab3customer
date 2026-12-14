part of '../screens/order_details_new_screen.dart';

class _OrderDetailsAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool blendWithStatus;

  const _OrderDetailsAppBar({required this.blendWithStatus});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color bar = blendWithStatus ? colors.headerTint : colors.card;
    final Color button = blendWithStatus ? colors.card : colors.surfaceMuted;

    return AppBar(
      backgroundColor: bar,
      surfaceTintColor: bar,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
        child: Row(children: [
          _CircleIconButton(
            icon: Icons.arrow_back,
            buttonColor: button,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: () => Get.back(),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Expanded(
            child: Text(
              'order_details'.tr,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimary),
            ),
          ),

          _CircleIconButton(
            image: Images.supprotIcon,
            buttonColor: button,
            tooltip: 'help_and_support'.tr,
            onTap: () => Get.toNamed(RouteHelper.getSupportRoute()),
          ),
        ]),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData? icon;
  final String? image;
  final Color buttonColor;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleIconButton({this.icon, this.image, required this.buttonColor, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: buttonColor,
        fixedSize: const Size(40, 40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const CircleBorder(),
        foregroundColor: context.appColors.textPrimary,
      ),
      icon: image != null
          ? Image.asset(image!, width: 20, height: 20)
          : Icon(icon, size: 22),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 6),
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: context.appColors.textHint,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
