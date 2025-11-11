import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:grocer_ai/generated/assets.dart';


import 'splash_logic.dart';


class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: GetBuilder<SplashController>(
        builder: (controller) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                Assets.assetsSplashscreen,
                fit: BoxFit.cover,
              ),
              FadeTransition(
                opacity: controller.fadeAnimation,
                child: ScaleTransition(
                  scale: controller.scaleAnimation,
                  child: Center(
                    child: Image.asset(
                      Assets.assetsImgIconTransparent,
                      width: AppSizes.width_80,
                      height: AppSizes.height_80,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
