import 'package:get/get.dart';
import 'package:grocer_ai/features/dashboard/grocery/grocery_view.dart';
import 'package:grocer_ai/features/dashboard/home/home_screens.dart';
import 'package:grocer_ai/features/dashboard/settings/settings_view.dart';
import 'package:grocer_ai/features/dashboard/summary/summary_view.dart';
import 'package:grocer_ai/features/dashboard/wishlist/wishlist_view.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:flutter/material.dart';

class DashboardLogic extends GetxController {


  int tabIndex = 0;

  final pages = <Widget>[
    HomeScreen(),
    GroceryView(),
    WishlistView(),
    SummaryView(),
    SettingsView(),
  ];

  void changeTab(int index) {
    tabIndex = index;
    update(); // triggers GetBuilder
  }

  @override
  void onInit() {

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
}
