import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_appbar.dart';
import 'package:grocer_ai/utils/color.dart';
import '../../../Widgets/common_button_one.dart';
import '../../../Widgets/dashboard_appbar.dart';
import '../../../Widgets/progress_dialog.dart';
import '../../../Widgets/text_form_field.dart';
import '../../../database/helper/database_helper.dart';
import '../../../database/helper/firestore_helper.dart';
import '../../../generated/assets.dart';
import '../../../utils/sizer_utils.dart';
import 'wishlist_logic.dart';
import 'package:grocer_ai/Widgets/common_text.dart';
import 'package:grocer_ai/utils/constant.dart';

class WishlistView extends StatelessWidget {
  const WishlistView({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GetBuilder<WishlistLogic>(
          builder: (logic) {
            return Scaffold(
              appBar: CommonAppBar(
                title: 'Manage Wishlist',
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: IconButton(
                      icon: Icon(
                        Icons.refresh,
                        color: Get.theme.colorScheme.inversePrimary,
                      ),
                      onPressed: logic.loadWishlist,
                    ),
                  ),
                ],
              ),

              body: logic.wishlist.isEmpty
                  ? const Center(child: Text("No wishlist items yet."))
                  : ListView.builder(
                      itemCount: logic.wishlist.length,
                      itemBuilder: (_, index) {
                        final item = logic.wishlist[index];
                        final isFulfilled = item.isFulfilled;

                        return Container(
                          margin: const EdgeInsets.only(
                            bottom: 12,
                            left: 12,
                            right: 12,
                            top: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Get.theme.colorScheme.inversePrimary,
                            // use theme-aware bg
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                            border: isFulfilled
                                ? Border.all(
                                    color: AppColor.colorPrimaryLight
                                        .withOpacity(0.3),
                                    width: 2,
                                  )
                                : null,
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            onTap: () => logic.openWishlistDialog(item: item),
                            title: CommonText(
                              text: item.name ?? 'item',
                              textColor: Get.theme.colorScheme.primary,
                              fontWeight: FontWeight.w500,
                              fontSize: AppFontSize.size_15,
                              textDecoration: isFulfilled
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Row(
                                children: [
                                  CommonText(
                                    text: "Cost: ${item.cost}",
                                    textColor: Get.theme.colorScheme.primary
                                        .withOpacity(isFulfilled ? 0.6 : 1.0),
                                    fontWeight: FontWeight.w400,
                                    fontSize: AppFontSize.size_14,
                                    textDecoration: isFulfilled
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                  const SizedBox(width: 4),
                                  CommonText(
                                    text: 'txtPKR'.tr,
                                    textColor: Get.theme.colorScheme.primary
                                        .withOpacity(isFulfilled ? 0.6 : 1.0),
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppFontSize.size_14,
                                    textDecoration: isFulfilled
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ],
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: isFulfilled,
                                  // activeColor: Get.theme.colorScheme.primary,
                                  // checkColor: Get.theme.colorScheme.onPrimary,
                                  onChanged: (value) async {
                                    await logic.toggleWishlistFulfillment(
                                      item,
                                      value ?? false,
                                    );
                                    // item.isFulfilled = value ?? false;
                                    // await DataBaseHelper.instance
                                    //     .updateWishlistItem(item);
                                    // await FireStoreHelper()
                                    //     .addOrUpdateWishlistItem(item);
                                    // logic.loadWishlist();
                                  },
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete,
                                    color: AppColor.colorOrange,
                                  ),
                                  onPressed: () =>
                                      logic.deleteWishlistItem(item.id!),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
              floatingActionButton: FloatingActionButton(
                heroTag: 'wishlist_fab',
                onPressed: () => logic.openWishlistDialog(),
                child: const Icon(Icons.add),
              ),
            );
          },
        ),
        GetBuilder<WishlistLogic>(
          id: Constant.idProVersionProgress,
          builder: (logic) {
            return ProgressDialog(
              inAsyncCall: logic.isShowProgress,
              child: const SizedBox(),
            );
          },
        ),
      ],
    );
  }
}

class WishlistBottomSheetDialog extends StatelessWidget {
  final bool isEdit;
  final VoidCallback onSave;

  const WishlistBottomSheetDialog({
    super.key,
    required this.isEdit,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: AppSizes.fullWidth,
          padding: EdgeInsets.all(AppSizes.height_3),
          decoration: BoxDecoration(
            color: Get.theme.colorScheme.surfaceVariant,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(
                bottom:
                    MediaQuery.of(context).viewInsets.bottom +
                    AppSizes.height_3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: AppSizes.height_3),
                  CommonText(
                    text: isEdit
                        ? 'txtEditWishlistItem'.tr
                        : 'txtAddWishlistItem'.tr,
                    textColor: Get.theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: AppFontSize.size_17,
                  ),
                  SizedBox(height: AppSizes.height_3),
                  CommonText(
                    text: 'txtEnterWishlistItemName'.tr,
                    textColor: Get.theme.colorScheme.primary,
                    fontWeight: FontWeight.w400,
                    fontSize: AppFontSize.size_14,
                    textAlign: TextAlign.start,
                  ),
                  SizedBox(height: AppSizes.height_1_7),
                  GetBuilder<WishlistLogic>(
                    id: Constant.idWishlistItemNameInput,
                    builder: (logic) {
                      return CommonTextFormFieldWithSuffix(
                        controller: logic.nameController,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp("[a-z A-Z á-ú Á-Ú 0-9]"),
                          ),
                        ],
                        hintText: '${'txtEnterWishlistItemName'.tr} *',
                        fillColor: Get.theme.colorScheme.surfaceVariant,
                        prefixIcon: Assets.iconsIcUserName,
                        shouldValidate: true,
                        validatorText: 'txtEnterWishlistItemName'.tr,
                      );
                    },
                  ),
                  SizedBox(height: AppSizes.height_2),
                  Row(
                    children: [
                      CommonText(
                        text: 'txtEnterWishlistItemPrice'.tr,
                        textColor: Get.theme.colorScheme.primary,
                        fontWeight: FontWeight.w400,
                        fontSize: AppFontSize.size_14,
                        textAlign: TextAlign.start,
                      ),
                      CommonText(
                        text: 'txtPKR'.tr,
                        textColor: Get.theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: AppFontSize.size_14,
                        textAlign: TextAlign.start,
                      ),
                    ],
                  ),
                  SizedBox(height: AppSizes.height_1_7),
                  GetBuilder<WishlistLogic>(
                    id: Constant.idWishlistItemPriceInput,
                    builder: (logic) {
                      return CommonTextFormFieldWithSuffix(
                        controller: logic.costController,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        hintText: 'txtEnterWishlistItemPrice'.tr,
                        // validatorType: Constant.validationTypePhone,
                        fillColor: Get.theme.colorScheme.surfaceVariant,
                        keyboardType: TextInputType.phone,
                        maxLength: 15,
                        prefixIcon: Assets.iconsIcPhone,
                        // validatorText: 'txtEnterValidPhoneNumber'.tr,
                      );
                    },
                  ),
                  SizedBox(height: AppSizes.height_2),
                  GetBuilder<WishlistLogic>(
                    id: Constant.idWishlistItemFulfilledCheckbox,
                    builder: (logic) {
                      return Row(
                        children: [
                          Checkbox(
                            //activeColor: Get.theme.colorScheme.secondary,
                            //checkColor: Get.theme.colorScheme.onPrimary,
                            value: logic.isFulfilled,

                            onChanged: (value) async {
                              logic.isFulfilled = value ?? false;
                              logic.update([
                                Constant.idWishlistItemFulfilledCheckbox,
                              ]);
                            },
                          ),
                          CommonText(
                            text: 'Is Fulfilled?',
                            textColor: Get.theme.colorScheme.primary,
                            fontSize: AppFontSize.size_13,
                          ),
                        ],
                      );
                    },
                  ),

                  SizedBox(height: AppSizes.height_4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      CommonButtonOne(
                        onTap: () => Get.back(),
                        backgroundColor: Get.theme.colorScheme.background,
                        text: 'Cancel',
                      ),
                      CommonButtonOne(
                        onTap: onSave,
                        text: isEdit ? 'Update' : 'Save',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        GetBuilder<WishlistLogic>(
          id: Constant.idProVersionProgress,
          builder: (logic) {
            return ProgressDialog(
              inAsyncCall: logic.isShowProgress,
              child: const SizedBox(),
            );
          },
        ),
      ],
    );
  }
}
