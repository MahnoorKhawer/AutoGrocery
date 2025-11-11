import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_text.dart';
import 'package:grocer_ai/generated/assets.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';

class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBackTap;
  final List<Widget>? actions;

  const CommonAppBar({
    super.key,
    required this.title,
    this.onBackTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    String lagType = Preference.shared.getString(Preference.selectedLanguage) ??
        Constant.languageEn;

    final hasBack = onBackTap != null;

    return Container(
      padding: Platform.isIOS
          ? EdgeInsets.zero
          : EdgeInsets.only(top: AppSizes.height_3_5),
      decoration: BoxDecoration(
        color: Get.context!.theme.colorScheme.primary,
        borderRadius: const BorderRadiusDirectional.only(
          bottomStart: Radius.circular(30),
          bottomEnd: Radius.circular(30),
        ),
      ),
      child: AppBar(
          backgroundColor:AppColor.transparent,
        //backgroundColor: Get.context!.theme.colorScheme.primary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.only(
            bottomStart: Radius.circular(30),
            bottomEnd: Radius.circular(30),
          ),
        ),
        elevation: 10,
        surfaceTintColor: Get.context!.theme.colorScheme.primary,
        shadowColor: Get.theme.colorScheme.primary.withOpacity(0.3),
        centerTitle: false,
        titleSpacing: hasBack ? AppSizes.width_1 : AppSizes.width_5,
        title: CommonText(
          text: title,
          textColor: Get.theme.colorScheme.inversePrimary,
          fontWeight: FontWeight.w600,
          fontSize: AppFontSize.size_18,
        ),
        leading: hasBack
            ? RotatedBox(
          quarterTurns:
          lagType == 'ar' || lagType == 'ur' || lagType == 'fa'
              ? 90
              : 0,
          child: Container(
            margin: EdgeInsetsDirectional.only(start: AppSizes.width_3),
            child: IconButton(
              color: Get.theme.colorScheme.inversePrimary,
              icon: Image.asset(
                Assets.iconsIcBackArrow,
                color: Get.theme.colorScheme.inversePrimary,
                height: AppSizes.height_2_5,
                width: AppSizes.height_2_5,
                fit: BoxFit.contain,
              ),
              onPressed: onBackTap ??
                      () {
                    Get.back();
                  },
            ),
          ),
        )
            : null,
        actions: actions ??
            [], // now you can pass multiple action widgets directly
      ),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(Platform.isIOS ? AppFontSize.size_50 : AppFontSize.size_40);
}
