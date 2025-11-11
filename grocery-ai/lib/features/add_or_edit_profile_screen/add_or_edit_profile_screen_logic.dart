import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/features/dashboard/settings/settings_logic.dart';

import 'package:grocer_ai/connectivity_manager/connectivity_manager.dart';
import 'package:grocer_ai/database/helper/database_helper.dart';
import 'package:grocer_ai/database/helper/firestore_helper.dart';

import 'package:grocer_ai/database/tables/user_table.dart';
import 'package:grocer_ai/routes/app_routes.dart';

import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:grocer_ai/utils/utils.dart';

import '../dashboard/home/home_controller.dart';

class AddOrEditProfileScreenLogic extends GetxController {
  TextEditingController userNameController = TextEditingController();
  TextEditingController userEmailController = TextEditingController();
  TextEditingController userPhoneController = TextEditingController();
  TextEditingController incomeController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  // String? selectedGender = Constant.genderList[0];
  String? selectedGender;

  bool isShowProgress = false;
  bool isEdit = false;
  var data = Get.parameters;
  UserTable? userData;

  // final ImagePicker _picker = ImagePicker();
  // XFile? pickedNewFile;
  // String? profileUrl;

  @override
  Future<void> onInit() async {
    // TODO: implement onInit
    super.onInit();
    isEdit = data[Constant.idIsEditProfile] == 'true';
    await setDataForEdit();
    update();
  }

  // @override
  // Future<void> onReady() async {
  //   // TODO: implement onReady
  //   super.onReady();
  //
  // }

  @override
  void onClose() {
    // TODO: implement onClose
    super.onClose();
  }

  Future<void> submitData(BuildContext context) async {
    if (!await InternetConnectivity.isInternetConnect(Get.context!)) {
      Utils.showToast(null, "txtCheckYourInternetConnectivity".tr);
      return;
    }
    if (formKey.currentState!.validate()) {
      try {
        isShowProgress = true;
        update([Constant.idProVersionProgress]);

        UserTable userTable = UserTable(
          uId: isEdit ? userData!.uId : null,
          email: userEmailController.text.trim(),
          name: userNameController.text,
          fcmToken: Utils.getFcmToken(),
          gender: selectedGender,
          phoneNumber: userPhoneController.text,
          profileImage: 'downloadUrl',
          income: incomeController.text,
        );

        if (isEdit) {
          DataBaseHelper.instance.updateUser(userTable);

          if (await InternetConnectivity.isInternetConnect(Get.context!)) {
            await FireStoreHelper().addUser(userTable);
          }

          isShowProgress = false;
          update([Constant.idProVersionProgress]);
          Preference.shared.setProfileAdded(true);
          Utils.showToast(Get.context!, 'txtProfileIsUpdatedSuccessfully'.tr);
          await Get.find<SettingsLogic>().getUserData();
          await Get.find<HomeController>().getUserData();
          Get.back();
          Get.back();
        } else {
          int userId = await DataBaseHelper.instance.insertUser(userTable);
          userTable.uId = userId;

          if (await InternetConnectivity.isInternetConnect(Get.context!)) {
            await FireStoreHelper().addUser(userTable);
          }

          isShowProgress = false;
          update([Constant.idProVersionProgress]);
          Preference.shared.setIsUserLogin(true);
          Preference.shared.setProfileAdded(true);
          Utils.showToast(Get.context!, 'txtProfileIsAddedSuccessfully'.tr);

          // Get.find<HomeController>().onTabSelected(0);

          Get.offAllNamed(
            AppRoutes.dashboard,
            parameters: {Constant.idIsFromLogIn: "true"},
          );
        }
      } catch (e) {
        isShowProgress = false;
        update([Constant.idProVersionProgress]);
        Debug.printLog(":::::${e.toString()}");
      }
    }
  }

  Future<void> setDataForEdit() async {
    if (isEdit) {
      final email = Preference.shared.getString(Preference.firebaseEmail);
      if (email == null) {
        Debug.printLog("❌ Email not found in preferences.");
        return;
      }

      final userList = await DataBaseHelper.instance.getUserData(email);

      if (userList.isEmpty) {
        Debug.printLog("❌ No user found in DB for email: $email");
        return;
      }

      userData = userList.first;

      userNameController.text = userData?.name ?? '';
      userPhoneController.text = userData?.phoneNumber ?? '';
      incomeController.text = userData?.income ?? '';
      selectedGender = userData?.gender;
      userEmailController.text = userData?.email ?? email;

      Debug.printLog("✅ Loaded user data for edit: ${userData?.toJson()}");

      update([
        Constant.idSelectGender,
        Constant.idSelectBloodGroup,
        Constant.idProfilePhoto,
      ]);
    } else {
      userEmailController.text =
          Preference.shared.getString(Preference.firebaseEmail) ?? '';
    }
  }


}
