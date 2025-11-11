import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_delete_conformation.dart';
import 'package:grocer_ai/Widgets/common_subscribe_dialog.dart';
import 'package:grocer_ai/connectivity_manager/connectivity_manager.dart';

import 'package:grocer_ai/generated/assets.dart';

import 'package:grocer_ai/main.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/utils/enums.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:grocer_ai/utils/utils.dart';
import 'package:intl/intl.dart';

import '../../../database/tables/user_table.dart';
import '../../../database/tables/wishlist_model.dart';
import '../../../services/background_task_service.dart';
import '../../../services/notification_service.dart';
import '../../../utils/color.dart';
import '../../sign_in/sign_in_controller.dart';
import 'package:grocer_ai/database/helper/database_helper.dart';

import '../main/dashboard_logic.dart';

class HomeController extends GetxController {
  String theme = AppThemeMode.light.toString();

  UserTable? userData;

  bool isFromLogin = false;
  var data = Get.parameters;

  // New properties for summary display
  double currentMonthSpending = 0.0;
  double currentMonthIncome = 0.0;
  double currentMonthSavings = 0.0;

  List<WishlistModel> affordableWishlistItems = [];
  bool isLoadingSummary = false;
  String currentMonthKey = DateFormat('yyyy-MM').format(DateTime.now());

  // Notifications
  int unreadNotificationCount = 0;

  Future<void> loadUnreadNotificationCount() async {
    final notifications = await DataBaseHelper.instance
        .getUnreadNotifications();
    unreadNotificationCount = notifications.length;
    update(['notificationBadge']);
  }

  //Monthly Expanse Predictions
  // Add these properties
  double predictedMonthlyExpense = 0.0;
  bool hasExpensePrediction = false;

  // Add this method after loadCurrentMonthSummary()
  Future<void> loadExpensePrediction() async {
    try {
      final hasEnoughData = await DataBaseHelper.instance
          .hasMinimumSpendingData();

      if (hasEnoughData) {
        predictedMonthlyExpense = await DataBaseHelper.instance
            .predictMonthlyExpense();
        hasExpensePrediction = true;
        Debug.printLog(
          "💰 Loaded expense prediction: PKR ${predictedMonthlyExpense.toStringAsFixed(0)}",
        );
      } else {
        hasExpensePrediction = false;
        Debug.printLog("⏳ Not enough data for expense prediction yet");
      }

      update([Constant.idHome]);
    } catch (e) {
      Debug.printLog("❌ Error loading expense prediction: $e");
      hasExpensePrediction = false;
    }
  }

  //

  /// ✅ NEW METHOD: Helper to refresh home screen after month operations
  Future<void> refreshHomeScreen() async {
    await loadCurrentMonthSummary();
    await loadAffordableWishlistItems();
    loadUnreadNotificationCount();
    loadExpensePrediction();
    update();
  }

  Future<void> _checkPendingLists() async {
    try {
      final now = DateTime.now();
      final currentMonthKey = DateFormat('yyyy-MM').format(now);

      // Check if there's a pending list
      final pendingList = await DataBaseHelper.instance.getPendingMonthlyList(
        currentMonthKey,
      );

      if (pendingList != null && pendingList['isConfirmed'] == 0) {
        Debug.printLog("🔔 Found pending list for $currentMonthKey");

        // Show dialog
        Get.dialog(
          AlertDialog(
            backgroundColor: AppColor.white,
            title: const Text(
              'Pending Monthly List 🛒',
              style: TextStyle(color: AppColor.black),
            ),
            content: Text(
              'You have a pending grocery list for ${DateFormat.MMMM().format(now)}. Would you like to review it now?',
              style: TextStyle(color: AppColor.black),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text(
                  'Later',
                  style: TextStyle(color: AppColor.black),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Get.back();
                  Get.toNamed(
                    AppRoutes.monthlyListConfirmation,
                    parameters: {'monthKey': currentMonthKey},
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.colorPrimaryLight,
                ),
                child: const Text(
                  'Review Now',
                  style: TextStyle(color: AppColor.white),
                ),
              ),
            ],
          ),
          barrierDismissible: false,
        );
      }
    } catch (e) {
      Debug.printLog("❌ Error checking pending lists: $e");
    }
  }

  @override
  Future<void> onInit() async {
    update([Constant.idHome]);
    Debug.printLog("isFromLogin: ${data[Constant.idIsFromLogIn]}");
    isFromLogin = data[Constant.idIsFromLogIn] == 'true';

    print("User-ID: " + Utils.getFirebaseUid());

    getCurrentTheme();

    await DataBaseHelper.instance
        .getUserData(Preference.shared.getString(Preference.firebaseEmail))
        .then((value) {
          userData = value.first;
        });
    await getUserData();

    // Load summary data
    await loadCurrentMonthSummary();

    // // In any controller or screen:
    // await BackgroundTaskService().generateNow();
    loadUnreadNotificationCount();
    loadExpensePrediction();

    //TODO: Uncomment & CHANGE THE DATE HERE
    //await NotificationService().showImmediateNotification('2026-02');
    await _checkPendingLists();
    super.onInit();
  }

  // Updated loadAffordableWishlistItems method with debugging

  Future<void> loadAffordableWishlistItems() async {
    try {
      Debug.printLog("🔍 Loading wishlist items...");

      final allWishlistItems = await DataBaseHelper.instance.getWishlistItems();
      Debug.printLog(
        "📦 Total wishlist items found: ${allWishlistItems.length}",
      );

      // Log all wishlist items for debugging
      for (var item in allWishlistItems) {
        Debug.printLog(
          "🎯 Wishlist item: ${item.name}, Cost: ${item.cost}, Fulfilled: ${item.isFulfilled}",
        );
      }

      Debug.printLog("💰 Current month savings: $currentMonthSavings");

      affordableWishlistItems = allWishlistItems.where((item) {
        if (item.isFulfilled) {
          Debug.printLog("❌ Item '${item.name}' is already fulfilled");
          return false;
        }

        final itemCost = double.tryParse(item.cost) ?? 0.0;
        Debug.printLog(
          "💵 Item '${item.name}' cost: $itemCost, Can afford: ${currentMonthSavings >= itemCost}",
        );

        return currentMonthSavings >= itemCost;
      }).toList();

      Debug.printLog(
        "✅ Affordable items count: ${affordableWishlistItems.length}",
      );

      // Sort by cost (cheapest first)
      affordableWishlistItems.sort((a, b) {
        final costA = double.tryParse(a.cost) ?? 0.0;
        final costB = double.tryParse(b.cost) ?? 0.0;
        return costA.compareTo(costB);
      });

      // Take only top 3 for home display
      if (affordableWishlistItems.length > 3) {
        affordableWishlistItems = affordableWishlistItems.take(3).toList();
      }

      Debug.printLog(
        "🏆 Final affordable items for display: ${affordableWishlistItems.length}",
      );
    } catch (e) {
      Debug.printLog("❌ Error loading affordable items: $e");
    }
  }

  // Updated loadCurrentMonthSummary method
  Future<void> loadCurrentMonthSummary() async {
    isLoadingSummary = true;
    update([Constant.idHome]);

    try {
      Debug.printLog("📊 Loading current month summary...");
      Debug.printLog("📅 Current month key: $currentMonthKey");

      // Get current month's grocery spending
      final groceryItems = await DataBaseHelper.instance.getGroceryItems(
        monthKey: currentMonthKey,
      );
      Debug.printLog("🛒 Total grocery items found: ${groceryItems.length}");

      // ✅ FIXED: Only count PURCHASED items AND exclude 'Wishlist' category
      // (Wishlist items are counted separately to avoid double-counting)
      double grocerySpending = groceryItems
          .where((item) =>
      item.isPurchased == true &&
          item.category != 'Wishlist' // ✅ Exclude wishlist items
      )
          .fold(0.0, (sum, item) {
        final cost = double.tryParse(item.cost) ?? 0.0;
        Debug.printLog("🧾 Grocery item: ${item.name}, Cost: $cost, Category: ${item.category}");
        return sum + cost;
      });

      Debug.printLog("💸 Grocery spending (excluding wishlist): $grocerySpending");

      // ✅ Get fulfilled wishlist expenses (counted separately)
      double wishlistSpending = await DataBaseHelper.instance
          .getFulfilledWishlistAmountForMonth(currentMonthKey);

      Debug.printLog("🎁 Wishlist spending: $wishlistSpending");

      // ✅ Calculate total spending (grocery + wishlist)
      currentMonthSpending = grocerySpending + wishlistSpending;

      Debug.printLog("💰 Total spending: $currentMonthSpending");

      // Get user income
      currentMonthIncome = double.tryParse(userData?.income ?? '0') ?? 0.0;
      Debug.printLog("💵 User income: $currentMonthIncome");

      // Calculate savings
      currentMonthSavings = currentMonthIncome - currentMonthSpending;
      Debug.printLog("💎 Available savings: $currentMonthSavings");

      // Get affordable wishlist items
      await loadAffordableWishlistItems();
    } catch (e) {
      Debug.printLog("❌ Error loading summary: $e");
    }

    isLoadingSummary = false;
    update([Constant.idHome]);
  }

  String getFormattedCurrency(double amount) {
    return 'PKR ${amount.toStringAsFixed(0)}';
  }

  void navigateToSummary() {
    // This would be called when user taps on a summary card
    Get.find<DashboardLogic>().changeTab(3); // Assuming summary is at index 3
  }

  void refreshSummaryData() {
    loadCurrentMonthSummary();
  }

  @override
  void dispose() {
    super.dispose();
  }

  // ... existing methods remain the same
  onThemeChanged(value) {
    theme = value.toString();
    if (theme == AppThemeMode.light.toString()) {
      Get.changeThemeMode(ThemeMode.light);
      Preference.shared.setAppTheme(Constant.appThemeLight);
    } else {
      Get.changeThemeMode(ThemeMode.dark);
      Preference.shared.setAppTheme(Constant.appThemeDark);
    }

    Future.delayed(const Duration(milliseconds: 200), () {
      Get.back();
      update([
        Constant.idSettingsTheme,
        Constant.idHome,
        Constant.idDrawerSheet,
      ]);
    });
  }

  getCurrentTheme() {
    theme = Utils.isLightTheme()
        ? AppThemeMode.light.toString()
        : AppThemeMode.dark.toString();
    update([Constant.idSettingsTheme, Constant.idHome, Constant.idDrawerSheet]);
  }

  getThemeString() {
    if (theme == AppThemeMode.dark.toString()) {
      return "txtDark".tr;
    } else {
      return "txtLight".tr;
    }
  }

  Future<void> getUserData() async {
    await DataBaseHelper.instance
        .getUserData(Preference.shared.getString(Preference.firebaseEmail))
        .then((value) {
          userData = value.first;
          update([Constant.idHome, Constant.idDrawerSheet]);
        });
  }
}
