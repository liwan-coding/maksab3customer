import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart/common/models/module_model.dart';
import 'package:sixam_mart/common/widgets/custom_image.dart';
import 'package:sixam_mart/common/widgets/custom_ink_well.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/helper/image_cache_helper.dart';
import 'package:sixam_mart/theme/app_colors.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/styles.dart';

class HomeNewModuleSectionWidget extends StatefulWidget {
  final bool isExpanded;
  final ValueChanged<bool>? onExpandedChanged;

  const HomeNewModuleSectionWidget({
    super.key,
    this.isExpanded = false,
    this.onExpandedChanged,
  });

  @override
  State<HomeNewModuleSectionWidget> createState() =>
      _HomeNewModuleSectionWidgetState();
}

class _HomeNewModuleSectionWidgetState
    extends State<HomeNewModuleSectionWidget> {
  static const int _collapsedCount = 5;

  bool get _isExpanded => widget.isExpanded;

  void _toggleExpanded() {
    widget.onExpandedChanged?.call(!_isExpanded);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SplashController>(
      builder: (splashController) {
        final List<ModuleModel>? apiModules = splashController.moduleList;

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.paddingSizeDefault,
            Dimensions.paddingSizeDefault,
            Dimensions.paddingSizeDefault,
            Dimensions.paddingSizeSmall,
          ),
          child: apiModules == null
              ? const _ModuleSectionShimmer()
              : apiModules.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: Dimensions.paddingSizeLarge,
                  ),
                  child: Center(
                    child: Text('no_module_found'.tr, style: robotoMedium),
                  ),
                )
              : _buildGrid(context, _mapApiModules(apiModules)),
        );
      },
    );
  }

  Widget _buildGrid(BuildContext context, List<_ModuleData> modules) {
    final bool canToggle = modules.length > _collapsedCount;
    final List<_ModuleData> visibleModules = (!canToggle || _isExpanded)
        ? modules
        : modules.sublist(0, _collapsedCount);

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (modules.length <= 2) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const double gap = Dimensions.paddingSizeSmall;
          final double side = (constraints.maxWidth - gap) / 2;
          return Row(
            children: [
              for (int i = 0; i < visibleModules.length; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                SizedBox(
                  width: side,
                  height: side,
                  child: _ModuleCard(
                    module: visibleModules[i],
                    onTap: () => Get.find<SplashController>()
                        .selectModuleByTabIndex(i + 1),
                  ),
                ),
              ],
            ],
          );
        },
      );
    }

    return Column(
      children: [
        ClipRect(
          child: AnimatedSize(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: StaggeredGrid.count(
              crossAxisCount: 12,
              mainAxisSpacing: Dimensions.paddingSizeSmall,
              crossAxisSpacing: Dimensions.paddingSizeSmall,
              children: visibleModules.asMap().entries.map((entry) {
                final int index = entry.key;
                final _ModuleData module = entry.value;
                final bool isExtra = index >= _collapsedCount;
                Widget card = _ModuleCard(
                  module: module,
                  onTap: () => Get.find<SplashController>()
                      .selectModuleByTabIndex(index + 1),
                );
                if (isExtra && !reduceMotion) {
                  card = TweenAnimationBuilder<double>(
                    key: ValueKey('module-extra-$index'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 16),
                        child: child,
                      ),
                    ),
                    child: card,
                  );
                }
                return StaggeredGridTile.extent(
                  crossAxisCellCount: _crossAxisCountFor(
                    module.layout,
                    modules.length,
                  ),
                  mainAxisExtent: _mainAxisExtentFor(module.layout),
                  child: card,
                );
              }).toList(),
            ),
          ),
        ),

        if (canToggle) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          Semantics(
            button: true,
            expanded: _isExpanded,
            label: _isExpanded ? 'see_less'.tr : 'see_more'.tr,
            child: ExcludeSemantics(
              child: InkWell(
                onTap: _toggleExpanded,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.paddingSizeDefault,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isExpanded ? 'see_less'.tr : 'see_more'.tr,
                          style: robotoSemiBold.copyWith(
                            color: context.appColors.textPrimary,
                            fontSize: Dimensions.fontSizeDefault,
                          ),
                        ),
                        const SizedBox(width: 2),
                        AnimatedRotation(
                          turns: _isExpanded ? 0.5 : 0,
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: context.appColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<_ModuleData> _mapApiModules(List<ModuleModel> apiModules) {
    return apiModules.asMap().entries.map((entry) {
      final int position = entry.key;
      final ModuleModel module = entry.value;
      final _ModuleStyle style = _resolveStyle(module, position);
      final _ModuleLayout layout = _layoutForPosition(
        position,
        apiModules.length,
      );
      final bool isLargeOrMedium =
          layout == _ModuleLayout.spotlight ||
          layout == _ModuleLayout.large ||
          layout == _ModuleLayout.mediumHorizontal;

      return _ModuleData(
        title: (module.moduleName ?? '').trim(),
        subtitle: isLargeOrMedium ? _resolveSubtitle(module) : '',
        iconUrl: module.iconFullUrl,
        fallbackIcon: _iconFor(module.moduleType),
        bgColor: style.bgColor,
        neutral: position >= _fixedBigCardColors.length,
        layout: layout,
        hasFlashSale: module.flashSale == 1,
        hasFreeDelivery: module.freeDelivery == 1,
        minDeliveryTime: _usefulDeliveryTime(module.minDeliveryTime),
        topOffer: module.topOffer,
      );
    }).toList();
  }

  String _resolveSubtitle(ModuleModel module) {
    final String description = _stripHtml(module.shortDescription ?? '');
    if (description.isNotEmpty) {
      return description;
    }
    final int? count = module.storesCount;
    if (count != null && count > 0) {
      return '$count ${'stores_available'.tr}';
    }
    return '';
  }

  String _stripHtml(String input) {
    if (input.isEmpty) {
      return '';
    }
    final String withoutTags = input.replaceAll(RegExp(r'<[^>]*>'), ' ');
    final String decoded = withoutTags
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'");
    return decoded.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// "0-0" and "min 0-0" come through as delivery times and read as broken.
  String _usefulDeliveryTime(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    final Iterable<int> numbers = RegExp(
      r'\d+',
    ).allMatches(value).map((match) => int.tryParse(match.group(0)!) ?? 0);
    if (numbers.isEmpty || numbers.every((number) => number <= 0)) return '';
    return value;
  }

  _ModuleLayout _layoutForPosition(int position, int total) {
    if (total <= 2) {
      return _ModuleLayout.spotlight;
    }
    if (position <= 1) {
      return _ModuleLayout.large;
    } else if (position == 2) {
      return _ModuleLayout.mediumHorizontal;
    } else if (position <= 4) {
      return _ModuleLayout.iconWithTitle;
    }
    return _ModuleLayout.wideIconWithTitle;
  }

  _ModuleStyle _resolveStyle(ModuleModel module, int position) {
    if (position < _fixedBigCardColors.length) {
      return _ModuleStyle(bgColor: _fixedBigCardColors[position]);
    }
    return const _ModuleStyle(bgColor: _neutralCardColor);
  }

  IconData _iconFor(String? moduleType) {
    return _moduleIcons[moduleType] ?? Icons.grid_view_rounded;
  }

  static const List<Color> _fixedBigCardColors = [
    Color(0xFFFFE8E1),
    Color(0xFFCFF7D3),
    Color(0xFFDBE9FF),
  ];

  static const Color _neutralCardColor = Color(0xFFF2F2F2);

  static const Map<String, IconData> _moduleIcons = {
    AppConstants.food: Icons.restaurant_rounded,
    AppConstants.grocery: Icons.local_grocery_store_rounded,
    AppConstants.pharmacy: Icons.medication_rounded,
    AppConstants.ecommerce: Icons.shopping_bag_rounded,
    AppConstants.taxi: Icons.local_taxi_rounded,
    AppConstants.parcel: Icons.inventory_2_rounded,
    AppConstants.ride: Icons.directions_car_rounded,
    AppConstants.service: Icons.home_repair_service_rounded,
  };

  int _crossAxisCountFor(_ModuleLayout layout, int totalCount) {
    if (totalCount == 1 && layout == _ModuleLayout.large) {
      return 12;
    }
    switch (layout) {
      case _ModuleLayout.spotlight:
        return 12;
      case _ModuleLayout.large:
      case _ModuleLayout.mediumHorizontal:
        return 6;
      case _ModuleLayout.iconWithTitle:
        return 3;
      case _ModuleLayout.wideIconWithTitle:
        return 4;
    }
  }

  double _mainAxisExtentFor(_ModuleLayout layout) {
    switch (layout) {
      case _ModuleLayout.spotlight:
        return 112;
      case _ModuleLayout.large:
        return 156;
      case _ModuleLayout.mediumHorizontal:
      case _ModuleLayout.iconWithTitle:
      case _ModuleLayout.wideIconWithTitle:
        return 100;
    }
  }
}

enum _ModuleLayout {
  spotlight,
  large,
  mediumHorizontal,
  iconWithTitle,
  wideIconWithTitle,
}

class _ModuleStyle {
  final Color bgColor;

  const _ModuleStyle({required this.bgColor});
}

class _ModuleData {
  final String title;
  final String subtitle;
  final String? iconUrl;
  final IconData fallbackIcon;
  final Color bgColor;
  final bool neutral;
  final _ModuleLayout layout;
  final bool hasFlashSale;
  final bool hasFreeDelivery;
  final String minDeliveryTime;
  final TopOffer? topOffer;

  const _ModuleData({
    required this.title,
    required this.subtitle,
    required this.iconUrl,
    required this.fallbackIcon,
    required this.bgColor,
    required this.neutral,
    required this.layout,
    required this.hasFlashSale,
    required this.hasFreeDelivery,
    required this.minDeliveryTime,
    this.topOffer,
  });
}

class _ModuleCard extends StatelessWidget {
  final _ModuleData module;
  final VoidCallback onTap;

  const _ModuleCard({required this.module, required this.onTap});

  // Module card background. The first tiles keep their light pastels. Later
  // tiles use the muted surface token. In dark mode each hue is laid over a
  // slightly elevated card so the (now light) text still reads.
  Color _resolveBackgroundColor(BuildContext context) {
    final bool light = Theme.of(context).brightness == Brightness.light;
    if (light) {
      return module.neutral ? context.appColors.surfaceMuted : module.bgColor;
    }
    final Color base = Color.alphaBlend(
      Colors.white.withValues(alpha: 0.06),
      Theme.of(context).cardColor,
    );
    return Color.alphaBlend(module.bgColor.withValues(alpha: 0.14), base);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: module.title,
      child: ExcludeSemantics(
        child: Container(
          decoration: BoxDecoration(
            color: _resolveBackgroundColor(context),
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          ),
          child: CustomInkWell(
            onTap: onTap,
            enableRippleEffect: true,
            radius: Dimensions.radiusLarge,
            padding: EdgeInsets.all(
              module.layout == _ModuleLayout.large ||
                      module.layout == _ModuleLayout.spotlight
                  ? 0
                  : Dimensions.paddingSizeSmall,
            ),
            child: _buildContent(context),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    switch (module.layout) {
      case _ModuleLayout.spotlight:
        return _buildSpotlight(context);
      case _ModuleLayout.large:
        return _buildLarge(context);
      case _ModuleLayout.mediumHorizontal:
        return _buildMediumHorizontal(context);
      case _ModuleLayout.iconWithTitle:
        return _buildIconWithTitle(context);
      case _ModuleLayout.wideIconWithTitle:
        return _buildIconWithTitle(context);
    }
  }

  Widget _buildSpotlight(BuildContext context) {
    final bool hasSubtitle = module.subtitle.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ModuleMark(
            iconUrl: module.iconUrl,
            fallbackIcon: module.fallbackIcon,
            width: 72,
            height: 56,
          ),
          const Spacer(),
          Text(
            module.title,
            style: robotoBold.copyWith(
              fontSize: Dimensions.fontSizeExtraLarge,
              color: context.appColors.textPrimary,
              height: 1.15,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (hasSubtitle) ...[
            const SizedBox(height: 4),
            Text(
              module.subtitle,
              style: robotoRegular.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: context.appColors.textPrimary.withValues(alpha: 0.72),
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLarge(BuildContext context) {
    final bool hasSubtitle = module.subtitle.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              top: Dimensions.paddingSizeSmall,
              start: Dimensions.paddingSizeSmall,
              end: Dimensions.paddingSizeSmall,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        module.title,
                        style: robotoBold.copyWith(
                          fontSize: Dimensions.fontSizeExtraLarge,
                          color: context.appColors.textPrimary,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (hasSubtitle) ...[
                        const SizedBox(height: 4),
                        Text(
                          module.subtitle,
                          style: robotoRegular.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: context.appColors.textPrimary.withValues(
                              alpha: 0.72,
                            ),
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                _ModuleMark(
                  iconUrl: module.iconUrl,
                  fallbackIcon: module.fallbackIcon,
                  width: 72,
                  height: 52,
                ),
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
          child: _ModulePillRow(module: module),
        ),
      ],
    );
  }

  Widget _buildMediumHorizontal(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    module.title,
                    style: robotoBold.copyWith(
                      fontSize: Dimensions.fontSizeLarge,
                      color: context.appColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (module.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      module.subtitle,
                      style: robotoRegular.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: context.appColors.textPrimary.withValues(
                          alpha: 0.72,
                        ),
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
              child: _ModuleVisual(
                iconUrl: module.iconUrl,
                fallbackIcon: module.fallbackIcon,
                size: 32,
              ),
            ),
          ],
        ),

        if (module.hasFlashSale)
          const PositionedDirectional(
            top: -4,
            end: -4,
            child: _FlashBadge(size: 16),
          ),
      ],
    );
  }

  Widget _buildIconWithTitle(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ModuleVisual(
                iconUrl: module.iconUrl,
                fallbackIcon: module.fallbackIcon,
                size: 32,
              ),
              if (module.title.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  module.title,
                  style: robotoBold.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: context.appColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (module.hasFlashSale)
          const PositionedDirectional(
            top: -2,
            end: -2,
            child: _FlashBadge(size: 16),
          ),
      ],
    );
  }
}

class _ModuleMark extends StatelessWidget {
  final String? iconUrl;
  final IconData fallbackIcon;
  final double width;
  final double height;

  const _ModuleMark({
    required this.iconUrl,
    required this.fallbackIcon,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasUrl = iconUrl != null && iconUrl!.isNotEmpty;
    if (!hasUrl) {
      return Icon(fallbackIcon, size: height * 0.7, color: context.appColors.textPrimary);
    }
    return CustomImage(
      image: iconUrl!,
      width: width,
      height: height,
      fit: BoxFit.contain,
      cacheWidth: ImageCacheHelper.pixels(context, width),
    );
  }
}

class _ModuleVisual extends StatelessWidget {
  final String? iconUrl;
  final IconData fallbackIcon;
  final double size;

  const _ModuleVisual({
    required this.iconUrl,
    required this.fallbackIcon,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasUrl = iconUrl != null && iconUrl!.isNotEmpty;
    if (hasUrl) {
      return CustomImage(
        image: iconUrl!,
        height: size,
        width: size,
        fit: BoxFit.contain,
        cacheWidth: ImageCacheHelper.pixels(context, size),
      );
    }
    return Icon(fallbackIcon, size: size, color: context.appColors.textPrimary);
  }
}

class _ModulePillRow extends StatelessWidget {
  final _ModuleData module;

  const _ModulePillRow({required this.module});

  String? _offerText() {
    final TopOffer? offer = module.topOffer;
    if (!module.hasFlashSale ||
        offer == null ||
        offer.discount == null ||
        offer.discount == 0) {
      return null;
    }
    final bool isPercent = offer.discountType == 'percent';
    final String symbol = isPercent
        ? '%'
        : (Get.find<SplashController>().configModel?.currencySymbol ?? '\$');
    return '${'up_to'.tr} ${offer.discount}$symbol ${'off'.tr}';
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pills = [];

    if (module.hasFlashSale) {
      pills.add(const _FlashBadge());
    }
    final String? offerText = _offerText();
    if (offerText != null) {
      pills.add(_Pill(text: offerText));
    }
    if (module.hasFreeDelivery) {
      pills.add(_Pill(text: 'free_delivery'.tr));
    }

    if (module.minDeliveryTime.isNotEmpty) {
      pills.add(
        _Pill(
          leading: Icon(
            Icons.access_time_rounded,
            size: 12,
            color: context.appColors.textPrimary.withValues(alpha: 0.8),
          ),
          text: module.minDeliveryTime,
        ),
      );
    }

    if (pills.isEmpty) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeSmall,
      ),
      child: Row(
        children: [
          for (int i = 0; i < pills.length; i++) ...[
            pills[i],
            if (i < pills.length - 1) const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final Widget? leading;
  final String text;

  const _Pill({this.leading, required this.text});

  @override
  Widget build(BuildContext context) {
    final bool light = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: leading == null ? 8 : 4,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: light
            ? context.appColors.card.withValues(alpha: 0.78)
            : Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          Text(
            text,
            style: robotoSemiBold.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: context.appColors.textPrimary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlashBadge extends StatelessWidget {
  const _FlashBadge({this.size = 18});
  final double? size;

  @override
  Widget build(BuildContext context) {
    final double box = size ?? 18;
    return ExcludeSemantics(
      child: Container(
        width: box,
        height: box,
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.electric_bolt_rounded,
          size: box * 0.58,
          color: Theme.of(context).colorScheme.onPrimary,
        ),
      ),
    );
  }
}

class _ModuleSectionShimmer extends StatelessWidget {
  const _ModuleSectionShimmer();

  @override
  Widget build(BuildContext context) {
    final Color baseColor = Theme.of(
      context,
    ).disabledColor.withValues(alpha: 0.15);
    return Shimmer(
      duration: const Duration(seconds: 2),
      child: StaggeredGrid.count(
        crossAxisCount: 12,
        mainAxisSpacing: Dimensions.paddingSizeSmall,
        crossAxisSpacing: Dimensions.paddingSizeSmall,
        children: [
          StaggeredGridTile.extent(
            crossAxisCellCount: 6,
            mainAxisExtent: 156,
            child: _shimmerTile(baseColor),
          ),
          StaggeredGridTile.extent(
            crossAxisCellCount: 6,
            mainAxisExtent: 156,
            child: _shimmerTile(baseColor),
          ),
          StaggeredGridTile.extent(
            crossAxisCellCount: 6,
            mainAxisExtent: 100,
            child: _shimmerTile(baseColor),
          ),
          StaggeredGridTile.extent(
            crossAxisCellCount: 3,
            mainAxisExtent: 100,
            child: _shimmerTile(baseColor),
          ),
          StaggeredGridTile.extent(
            crossAxisCellCount: 3,
            mainAxisExtent: 100,
            child: _shimmerTile(baseColor),
          ),
        ],
      ),
    );
  }

  Widget _shimmerTile(Color color) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      ),
    );
  }
}
