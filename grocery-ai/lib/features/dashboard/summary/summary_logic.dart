import 'package:get/get.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../database/helper/database_helper.dart';
import '../../../database/helper/firestore_helper.dart';
import '../../../database/tables/user_table.dart';
import '../../../database/tables/wishlist_model.dart';
import '../../../utils/debug.dart';

import 'package:get/get.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../database/helper/database_helper.dart';
import '../../../database/helper/firestore_helper.dart';
import '../../../database/tables/user_table.dart';
import '../../../database/tables/wishlist_model.dart';
import '../../../utils/debug.dart';

class SummaryLogic extends GetxController {
  // Monthly summary data
  double monthlyIncome = 0.0;
  double monthlyGrocerySpending = 0.0;
  double monthlySavings = 0.0;

  // Current month key - FIXED: Initialize with current month
  String selectedMonthKey = DateFormat('yyyy-MM').format(DateTime.now());

  // Month options for dropdown - FIXED: Better initialization
  RxList<String> monthOptions = <String>[].obs;

  // User data
  UserTable? userData;

  // Wishlist data
  List<WishlistModel> wishlistItems = [];
  List<WishlistModel> affordableItems = [];
  List<WishlistModel> unaffordableItems = [];

  // Loading states
  bool isLoading = false;
  bool isWishlistLoading = false;

  @override
  void onInit() {
    super.onInit();
    initializeData();
  }

  Future<void> initializeData() async {
    isLoading = true;
    update();

    await loadUserData();
    await initMonthOptions();
    await calculateMonthlySummary();
    await loadWishlistData();
    await analyzeWishlistFulfillment();

    isLoading = false;
    update();
  }

  Future<void> loadUserData() async {
    try {
      final users = await DataBaseHelper.instance
          .getUserData(Preference.shared.getString(Preference.firebaseEmail));
      if (users.isNotEmpty) {
        userData = users.first;
        monthlyIncome = double.tryParse(userData?.income ?? '0') ?? 0.0;
        Debug.printLog("💰 Loaded monthly income: $monthlyIncome");
      }
    } catch (e) {
      Debug.printLog("❌ Error loading user data: $e");
    }
  }

  // FIXED: Better month initialization with proper sorting
  Future<void> initMonthOptions() async {
    try {
      final groceryItems = await DataBaseHelper.instance.getGroceryItems();
      final currentMonthKey = DateFormat('yyyy-MM').format(DateTime.now());

      if (groceryItems.isEmpty) {
        // If no grocery data, just show current month
        selectedMonthKey = currentMonthKey;
        monthOptions.value = [currentMonthKey];
        Debug.printLog("📅 No grocery data, using current month: $currentMonthKey");
        return;
      }

      // Extract unique months from grocery data
      final uniqueMonths = groceryItems
          .map((e) => e.monthKey)
          .where((key) => key.isNotEmpty)
          .toSet()
          .toList();

      // Add current month if not present
      if (!uniqueMonths.contains(currentMonthKey)) {
        uniqueMonths.add(currentMonthKey);
      }

      // Sort chronologically (newest first): 2025-10, 2025-09, etc.
      uniqueMonths.sort((a, b) => b.compareTo(a));

      monthOptions.value = uniqueMonths;

      // Set selected month to current month if available, otherwise use the newest
      if (uniqueMonths.contains(currentMonthKey)) {
        selectedMonthKey = currentMonthKey;
      } else {
        selectedMonthKey = uniqueMonths.first;
      }

      Debug.printLog("📅 Month options: $uniqueMonths");
      Debug.printLog("📅 Selected month: $selectedMonthKey");
    } catch (e) {
      Debug.printLog("❌ Error initializing month options: $e");
      selectedMonthKey = DateFormat('yyyy-MM').format(DateTime.now());
      monthOptions.value = [selectedMonthKey];
    }
  }

  Future<void> calculateMonthlySummary() async {
    try {
      final groceryItems = await DataBaseHelper.instance
          .getGroceryItems(monthKey: selectedMonthKey);

      // ✅ Calculate only purchased items AND exclude 'Wishlist' category
      // (Wishlist items are counted separately to avoid double-counting)
      monthlyGrocerySpending = groceryItems
          .where((item) =>
      item.isPurchased == true &&
          item.category != 'Wishlist' // ✅ Exclude wishlist items
      )
          .fold(0.0, (sum, item) {
        final cost = double.tryParse(item.cost) ?? 0.0;
        return sum + cost;
      });

      // ✅ Get fulfilled wishlist spending (counted separately)
      double wishlistSpending = await DataBaseHelper.instance
          .getFulfilledWishlistAmountForMonth(selectedMonthKey);

      // ✅ Calculate total spending (grocery + wishlist)
      double totalSpending = monthlyGrocerySpending + wishlistSpending;

      // Calculate savings
      monthlySavings = monthlyIncome - totalSpending;

      // ✅ Better logging with breakdown
      Debug.printLog("📊 Monthly Summary for $selectedMonthKey:");
      Debug.printLog("💰 Income: $monthlyIncome");
      Debug.printLog("🛒 Grocery Spending: $monthlyGrocerySpending");
      Debug.printLog("🎁 Wishlist Spending: $wishlistSpending");
      Debug.printLog("💸 Total Spending: $totalSpending");
      Debug.printLog("💎 Savings: $monthlySavings");

      update();
    } catch (e) {
      Debug.printLog("❌ Error calculating monthly summary: $e");
      monthlyGrocerySpending = 0.0;
      monthlySavings = monthlyIncome;
    }
  }
  Future<void> loadWishlistData() async {
    try {
      isWishlistLoading = true;
      update();

      wishlistItems = await DataBaseHelper.instance.getWishlistItems();
      Debug.printLog("🎯 Loaded ${wishlistItems.length} wishlist items");

      isWishlistLoading = false;
      update();
    } catch (e) {
      Debug.printLog("❌ Error loading wishlist data: $e");
      isWishlistLoading = false;
      update();
    }
  }

  Future<void> analyzeWishlistFulfillment() async {
    affordableItems.clear();
    unaffordableItems.clear();

    for (var item in wishlistItems) {
      if (item.isFulfilled) continue; // Skip already fulfilled items

      final itemCost = double.tryParse(item.cost) ?? 0.0;

      if (monthlySavings >= itemCost) {
        affordableItems.add(item);
      } else {
        unaffordableItems.add(item);
      }
    }

    // Sort affordable items by cost (cheapest first)
    affordableItems.sort((a, b) {
      final costA = double.tryParse(a.cost) ?? 0.0;
      final costB = double.tryParse(b.cost) ?? 0.0;
      return costA.compareTo(costB);
    });

    // Sort unaffordable items by how much more money is needed
    unaffordableItems.sort((a, b) {
      final costA = double.tryParse(a.cost) ?? 0.0;
      final costB = double.tryParse(b.cost) ?? 0.0;
      final neededA = costA - monthlySavings;
      final neededB = costB - monthlySavings;
      return neededA.compareTo(neededB);
    });

    Debug.printLog("🎯 Wishlist Analysis: ${affordableItems.length} affordable, ${unaffordableItems.length} unaffordable");
    update();
  }

  // FIXED: Proper month change handling with reactive updates
  void onMonthChanged(String? newMonthKey) {
    if (newMonthKey != null && newMonthKey != selectedMonthKey) {
      selectedMonthKey = newMonthKey;
      Debug.printLog("📅 Month changed to: $newMonthKey");
      calculateMonthlySummary();
      analyzeWishlistFulfillment(); // Recalculate wishlist affordability
    }
  }

  String getFormattedCurrency(double amount) {
    // Improved formatting with commas for large numbers
    final formatter = NumberFormat('#,##0', 'en_US');
    return 'PKR ${formatter.format(amount.abs())}';
  }

  // FIXED: Better month display formatting
  String getMonthDisplayName(String monthKey) {
    try {
      final date = DateFormat('yyyy-MM').parse(monthKey);
      return DateFormat('MMM yyyy').format(date); // Oct 2024, Sep 2024, etc.
    } catch (e) {
      Debug.printLog("❌ Error formatting month: $monthKey");
      return monthKey;
    }
  }

  Color getSavingsColor() {
    if (monthlySavings > 0) {
      return Colors.green;
    } else if (monthlySavings == 0) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  String getSavingsText() {
    if (monthlySavings > 0) {
      return 'Great! You saved ${getFormattedCurrency(monthlySavings)} this month';
    } else if (monthlySavings == 0) {
      return 'You broke even this month';
    } else {
      return 'You overspent by ${getFormattedCurrency(monthlySavings.abs())} this month';
    }
  }

  // Enhanced wishlist analysis
  String getWishlistSummary() {
    final totalUnfulfilled = wishlistItems.where((item) => !item.isFulfilled).length;
    if (totalUnfulfilled == 0) {
      return "All wishlist items fulfilled!";
    }

    if (affordableItems.isNotEmpty) {
      return "You can afford ${affordableItems.length} of ${totalUnfulfilled} wishlist items";
    } else {
      return "Save more to afford your ${totalUnfulfilled} wishlist items";
    }
  }

  Future<void> markWishlistItemAsFulfilled(WishlistModel item) async {
    try {
      item.isFulfilled = true;
      await DataBaseHelper.instance.updateWishlistItem(item);
      await FireStoreHelper().addOrUpdateWishlistItem(item);

      await loadWishlistData();
      await analyzeWishlistFulfillment();

      Get.snackbar(
        'Success',
        '${item.name} marked as fulfilled!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Debug.printLog("❌ Error marking item as fulfilled: $e");
      Get.snackbar(
        'Error',
        'Failed to update item status',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void refreshData() {
    initializeData();
  }

  // Helper getters for better code organization
  int get totalWishlistItems => wishlistItems.length;
  int get fulfilledWishlistItems => wishlistItems.where((item) => item.isFulfilled).length;
  int get pendingWishlistItems => wishlistItems.where((item) => !item.isFulfilled).length;

  double get budgetUtilization => monthlyIncome > 0 ? (monthlyGrocerySpending / monthlyIncome) * 100 : 0.0;

  String get budgetStatus {
    if (budgetUtilization <= 50) return "Conservative";
    if (budgetUtilization <= 75) return "Moderate";
    if (budgetUtilization <= 90) return "High";
    return "Over Budget";
  }


  int get fulfilledWishlistCount =>
      wishlistItems.where((item) => item.isFulfilled).length;

  Future<double> getWishlistSpendingForMonth() async {
    return await DataBaseHelper.instance
        .getFulfilledWishlistAmountForMonth(selectedMonthKey);
  }

  Future<List<WishlistModel>> getFulfilledWishlistItems() async {
    return await DataBaseHelper.instance
        .getFulfilledWishlistForMonth(selectedMonthKey);
  }
}
