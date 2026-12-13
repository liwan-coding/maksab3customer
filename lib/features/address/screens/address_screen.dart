import 'package:sixam_mart/common/widgets/custom_ink_well.dart';
import 'package:sixam_mart/features/address/controllers/address_controller.dart';
import 'package:sixam_mart/features/address/widgets/address_confirmation_dialogue.dart';
import 'package:sixam_mart/common/widgets/address_widget.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/util/dimensions.dart';
import 'package:sixam_mart/util/images.dart';
import 'package:sixam_mart/util/styles.dart';
import 'package:sixam_mart/common/widgets/custom_app_bar.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/common/widgets/footer_view.dart';
import 'package:sixam_mart/common/widgets/menu_drawer.dart';
import 'package:sixam_mart/common/widgets/no_data_screen.dart';
import 'package:sixam_mart/common/widgets/not_logged_in_screen.dart';
import 'package:sixam_mart/common/widgets/web_page_title_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Height of one saved-address card on a phone.
///
/// The card's own padding is fixed. The two lines grow with the text scale,
/// and the edit/delete buttons need 48. Whichever is taller sets the row.
double _addressCardExtent(BuildContext context) {
  final double textScale = MediaQuery.textScalerOf(context).scale(1);
  final double typeLine = 21 * textScale;
  final double addressLine = 18 * textScale;
  final double textRow = typeLine + Dimensions.paddingSizeExtraSmall + addressLine;
  const double iconButtons = 48;
  final double row = textRow > iconButtons ? textRow : iconButtons;
  const double verticalChrome = Dimensions.paddingSizeSmall + (Dimensions.paddingSizeSmall * 2);
  return row + verticalChrome + 4;
}

class AddressScreen extends StatefulWidget {
  final bool fromDashboard;
  const AddressScreen({super.key, this.fromDashboard = false});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    initCall();
  }

  void initCall(){
    if(AuthHelper.isLoggedIn()) {
      Get.find<AddressController>().getAddressList();
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isLoggedIn = AuthHelper.isLoggedIn();
    return GetBuilder<AddressController>(
      builder: (addressController) {
        return Scaffold(
          appBar: CustomAppBar(title: 'my_address'.tr, backButton: widget.fromDashboard ? false : true),
          endDrawer: const MenuDrawer(), endDrawerEnableOpenDragGesture: false,
          floatingActionButton: ResponsiveHelper.isDesktop(context) || !isLoggedIn ? null : (addressController.addressList != null
          && addressController.addressList!.isEmpty) ? null : FloatingActionButton(
            backgroundColor: Theme.of(context).primaryColor,
            onPressed: () => Get.toNamed(RouteHelper.getAddAddressRoute(false, false, 0, isNavbar: true)),
            child: const Icon(Icons.add, color: Colors.white),
          ),
          floatingActionButtonLocation: ResponsiveHelper.isDesktop(context) ? FloatingActionButtonLocation.centerFloat : null,
          body: Container(
            height: context.height,
            decoration: BoxDecoration(image: DecorationImage(
                image: AssetImage(ResponsiveHelper.isDesktop(context) ? Images.addressCity : Images.city),
                alignment: ResponsiveHelper.isDesktop(context) ? Alignment.center : Alignment.bottomCenter,
              fit: BoxFit.fitWidth,
            ),

            ),
            child: isLoggedIn ? RefreshIndicator.adaptive(
              onRefresh: () async {
                await addressController.getAddressList();
              },
              child: SingleChildScrollView(
                controller: scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    WebScreenTitleWidget(title: 'address'.tr),
                    Center(child: FooterView(
                      minHeight: 0.45,
                      child: SizedBox(
                        width: Dimensions.webMaxWidth,
                        child: Column(
                          children: [
                            ResponsiveHelper.isDesktop(context) ? const SizedBox( height: Dimensions.paddingSizeSmall) : const SizedBox(),

                            addressController.addressList != null ? addressController.addressList!.isNotEmpty ?
                            Padding(
                              padding: ResponsiveHelper.isMobile(context) ? const EdgeInsets.all(Dimensions.paddingSizeSmall) : EdgeInsets.zero,
                              child: GridView.builder(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisSpacing: Dimensions.paddingSizeLarge,
                                  mainAxisSpacing: ResponsiveHelper.isDesktop(context) ? Dimensions.paddingSizeLarge : 0.01,
                                  // Phone cells used to be width / 4.8, which left the text
                                  // column about 40.8px. The type line, gap, and address line
                                  // need 42, so the card overflowed by 1.2px. A fixed extent
                                  // follows the text scale instead of the screen width.
                                  childAspectRatio: 4,
                                  mainAxisExtent: ResponsiveHelper.isMobile(context) ? _addressCardExtent(context) : null,
                                  crossAxisCount: ResponsiveHelper.isMobile(context) ? 1 : 3,
                                ),
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemCount: ResponsiveHelper.isDesktop(context) ? (addressController.addressList!.length + 1) : addressController.addressList!.length ,
                                itemBuilder: (context, index) {
                                  return (ResponsiveHelper.isDesktop(context) && (index == addressController.addressList!.length)) ?
                                  Container(
                                      margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                                      decoration:  BoxDecoration(
                                        color: Theme.of(context).cardColor,
                                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                                        boxShadow: [BoxShadow(color: Theme.of(context).primaryColor.withValues(alpha: 0.1), blurRadius: 5, spreadRadius: 1)],
                                      ),
                                      child: CustomInkWell(
                                        onTap: () => Get.toNamed(RouteHelper.getAddAddressRoute(false, false, 0)),
                                        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                                        radius: Dimensions.radiusDefault,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Icon(Icons.add_circle_outline, color: Theme.of(context).primaryColor),
                                            const SizedBox(height: Dimensions.paddingSizeSmall),
                                            Text('add_new_address'.tr, style: robotoRegular.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeSmall)),
                                          ],
                                        ),
                                      )
                                  ) :
                                  AddressWidget(
                                    address: addressController.addressList![index], fromAddress: true,
                                    onTap: () {
                                      Get.toNamed(RouteHelper.getMapRoute(addressController.addressList![index], 'address', false, slug: 'address'));
                                    },
                                    onEditPressed: () {
                                      Get.toNamed(RouteHelper.getEditAddressRoute(addressController.addressList![index]));
                                    },
                                    onRemovePressed: () {
                                      if(Get.isSnackbarOpen) {
                                        Get.back();
                                      }
                                      Get.dialog(AddressConfirmDialogue(
                                          icon: Images.locationConfirm,
                                          title: 'are_you_sure'.tr,
                                          description: 'you_want_to_delete_this_location'.tr,
                                          onYesPressed: () {
                                            addressController.deleteUserAddressByID(addressController.addressList![index].id, index).then((response) {
                                              Get.back();
                                              showCustomSnackBar(response.message, isError: !response.isSuccess);
                                            });
                                          }),
                                      );
                                    },
                                  );
                                },
                              ),
                            ) : NoDataScreen(text: 'no_saved_address_found'.tr, fromAddress: true) : const Center(child: CircularProgressIndicator.adaptive()),
                          ],
                        ),
                      ),
                    ))
                  ],
                ),
              ),
            ) :  NotLoggedInScreen(callBack: (value) {
              initCall();
              setState(() {});
            }),
          ),
          bottomNavigationBar: widget.fromDashboard ? Container(height: GetPlatform.isIOS ? 80 : 65) : const SizedBox(),
        );
      }
    );
  }
}
