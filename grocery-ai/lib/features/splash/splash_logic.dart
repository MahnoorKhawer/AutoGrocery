import 'package:get/get.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:flutter/material.dart';

class SplashController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late final AnimationController animationController;
  late final Animation<double> fadeAnimation;
  late final Animation<double> scaleAnimation;

  @override
  void onInit() {
    super.onInit();

    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeIn),
    );

    scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeOutBack),
    );

    animationController.forward(); // Start animation
  }

  @override
  void onReady() {
    super.onReady();
    _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    await Future.delayed(const Duration(seconds: 3));

    final isUserIntroduction = Preference.shared.getIsIntroduction();
    final isUserGetStarted = Preference.shared.getIsGetStarted();
    final isUserLoggedIn = Preference.shared.getIsUserLogin();
    final isUserProfileAdded = Preference.shared.getProfileAdded();

    if (!isUserIntroduction) {
      Get.offAllNamed(AppRoutes.introduction);
    } else {
      if (!isUserGetStarted) {
        Get.offAllNamed(AppRoutes.getStarted);
      } else {
        if (!isUserLoggedIn) {
          Get.offAllNamed(AppRoutes.signIn);
        } else {
          if (!isUserProfileAdded) {
            Get.offAllNamed(AppRoutes.addOrEditProfile);
          } else {
            Get.offAllNamed(AppRoutes.dashboard);
          }
        }
      }
    }
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }
}
