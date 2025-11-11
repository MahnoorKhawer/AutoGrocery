import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:grocer_ai/Widgets/common_text.dart';

class DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? userName;
  final String? userImage;
  final String? title;
  final List<Widget>? actions;

  const DashboardAppBar({
    super.key,
    this.userName,
    this.userImage,
    this.title,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    String lagType =
        Preference.shared.getString(Preference.selectedLanguage) ??
        Constant.languageEn;

    return Container(
      // padding: Platform.isIOS
      //     ? EdgeInsets.zero
      //     : EdgeInsets.only(top: AppSizes.height_0_5),
      decoration: BoxDecoration(
        color: Get.theme.colorScheme.inversePrimary,
        borderRadius: const BorderRadiusDirectional.only(
          bottomStart: Radius.circular(30),
          bottomEnd: Radius.circular(30),
        ),
      ),
      child: AppBar(
        backgroundColor: Get.theme.colorScheme.primary,
        automaticallyImplyLeading: false,
        elevation: 8,
        centerTitle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.only(
            bottomStart: Radius.circular(30),
            bottomEnd: Radius.circular(30),
          ),
        ),
        titleSpacing: AppSizes.width_3,
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: AppSizes.width_3),
            // Welcome & Name
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: AppSizes.width_2),
                CommonText(
                  text: title ?? 'Welcome',
                  textColor: Get.theme.colorScheme.inversePrimary,
                  fontSize: AppFontSize.size_14,
                  fontWeight: FontWeight.w400,
                ),
                SizedBox(height: AppSizes.width_1),
                CommonText(
                  text: userName ?? 'User',
                  textColor: Get.theme.colorScheme.inversePrimary,
                  fontSize: AppFontSize.size_16,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
          ],
        ),
        actions: actions ?? [],
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
    Platform.isIOS ? AppFontSize.size_50 : AppFontSize.size_40,
  );
}
