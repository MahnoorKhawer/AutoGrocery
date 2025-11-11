import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:grocer_ai/generated/assets.dart';

import 'dashboard_logic.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dashboard_logic.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DashboardLogic>(
      builder: (controller) {
        return Scaffold(
          body: IndexedStack(
            index: controller.tabIndex,
            children: controller.pages,
          ),
          bottomNavigationBar: BottomNavigationBar(
            backgroundColor: AppColor.colorTextWhite,
            currentIndex: controller.tabIndex,
            onTap: controller.changeTab,
            selectedItemColor: AppColor.darkBlue,
            unselectedItemColor: AppColor.gray,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_filled),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.list_alt),
                label: 'Grocery',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.star),
                label: 'Wishlist',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.pie_chart),
                label: 'Summary',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
