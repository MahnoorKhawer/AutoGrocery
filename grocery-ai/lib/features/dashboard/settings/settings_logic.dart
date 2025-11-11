import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../Widgets/common_delete_conformation.dart';
import '../../../Widgets/pick_form_dialog.dart';
import '../../../connectivity_manager/connectivity_manager.dart';
import '../../../database/helper/database_helper.dart';
import '../../../database/tables/user_table.dart';
import '../../../generated/assets.dart';
import '../../../utils/constant.dart';
import '../../../utils/sizer_utils.dart';
import '../../../utils/utils.dart';
import '../../sign_in/sign_in_controller.dart';

class SettingsLogic extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  UserTable? userData;
  final ImagePicker _picker = ImagePicker();
  File? localAvatarFile; // local file reference

  static const String keyProfileAvatar = "profile_avatar_path";

  Future<void> getUserData() async {
    await DataBaseHelper.instance
        .getUserData(Preference.shared.getString(Preference.firebaseEmail))
        .then((value) {
          if (value.isNotEmpty) {
            userData = value.first;
          }
          update();
        });
  }

  /// Open custom PickFormDialog
  void openImagePickerDialog() {
    showModalBottomSheet(
      backgroundColor: Colors.transparent,
      context: Get.context!,
      builder: (context) => PickFormDialog(
        title: 'txtPickImage'.tr,
        onTapGallery: () => pickImage(ImageSource.gallery),
        onTapCamera: () => pickImage(ImageSource.camera),
      ),
    );
  }

  /// Pick and save avatar locally
  Future<void> pickImage(ImageSource source) async {
    Get.back(); // close bottom sheet
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      localAvatarFile = File(pickedFile.path);
      await Preference.shared.setString(keyProfileAvatar, pickedFile.path);
      update();
      update([Constant.idProfilePhoto]);
    }
  }

  Future<void> _loadLocalAvatar() async {
    final savedPath = Preference.shared.getString(keyProfileAvatar);
    if (savedPath != null && File(savedPath).existsSync()) {
      localAvatarFile = File(savedPath);
    }
    update([Constant.idProfilePhoto]);
  }

  void removeAvatar() async {
    localAvatarFile = null;
    await Preference.shared.remove(keyProfileAvatar);
    update([Constant.idProfilePhoto]);
  }



  @override
  void onInit() async {
    await getUserData();
    await _loadLocalAvatar();
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
  }

  @override
  void onClose() {
    super.onClose();
  }

  /// Pick image from gallery/camera
  Future<void> pickAvatar(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      localAvatarFile = File(pickedFile.path);
      await Preference.shared.setString(keyProfileAvatar, pickedFile.path);
      update([Constant.idProfilePhoto]);
    }
  }



  ///Signout
  singOut(context) async {
    if (await InternetConnectivity.isInternetConnect(context)) {
      try {
        // await syncDataToFirebase();
        await _auth.signOut();
        await Get.put<SignInController>(SignInController()).logoutGoogle();
        Preference.shared.setIsUserLogin(false);
        Preference.shared.setProfileAdded(false);
        await DataBaseHelper.instance.deleteUser();

        Get.deleteAll(force: true);

        Get.offAllNamed(AppRoutes.signIn);
        Utils.showToast(context, "toastLogOut".tr);
      } catch (e) {
        Utils.showToast(context, e.toString());
      }
    } else {
      Utils.showToast(context, "txtCheckYourInternetConnectivity".tr);
    }
  }

  onTapSingOut(BuildContext context) {
    Scaffold.of(context).closeDrawer();
    return showModalBottomSheet(
      backgroundColor: Colors.transparent,
      context: Get.context!,
      builder: (context) => DeleteConformation(
        title: 'txtQLogOut'.tr,
        description: 'txtLogOutDescription'.tr,
        buttonText: 'txtLogOut'.tr,
        image: Utils.isLightTheme()
            ? Assets.iconsIcLogoutImg
            : Assets.iconsIcLogoutImgDark,
        imageHeight: AppSizes.height_21,
        imageWidth: AppSizes.height_21,
        onTapDelete: () {
          singOut(context);
        },
      ),
    );
    // Get.dialog(const SignOutDialog(), useSafeArea: false);
  }
}
