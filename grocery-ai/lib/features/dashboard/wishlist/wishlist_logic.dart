import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:grocer_ai/features/dashboard/wishlist/wishlist_view.dart';

import '../../../database/helper/firestore_helper.dart';
import '../../../database/tables/grocery_item_table.dart';
import '../../../database/tables/wishlist_model.dart';

import 'package:grocer_ai/database/helper/database_helper.dart';

import '../../../utils/constant.dart';
import '../../../utils/debug.dart';
import '../../../utils/utils.dart';
import '../home/home_controller.dart';
import '../summary/summary_logic.dart';

class WishlistLogic extends GetxController {
  final List<WishlistModel> wishlist = [];
  final nameController = TextEditingController();
  final costController = TextEditingController();

  bool isShowProgress = false;

  @override
  void onInit() {
    super.onInit();
    loadWishlist();
  }

  void openWishlistDialog({WishlistModel? item}) {
    if (item != null) {
      nameController.text = item.name;
      costController.text = item.cost;
      isFulfilled = item.isFulfilled;
      editingItemId = item.id;
    } else {
      nameController.clear();
      costController.clear();
      isFulfilled = false;
      editingItemId = null;
    }

    showModalBottomSheet(
      context: Get.context!,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => WishlistBottomSheetDialog(
        isEdit: item != null,
        onSave: () => saveWishlistItem(),
      ),
    );
  }

  int? editingItemId;
  bool isFulfilled = false;

  Future<void> saveWishlistItem() async {
    if (nameController.text.isEmpty || costController.text.isEmpty) {
      Get.snackbar(
        'Validation Error',
        'Please fill in all required fields',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    isShowProgress = true;
    update([Constant.idProVersionProgress]);

    try {
      final item = WishlistModel(
        id: editingItemId, // This will be null for new items
        name: nameController.text.trim(),
        cost: costController.text.trim(),
        isFulfilled: isFulfilled,
      );

      int resultId;

      if (editingItemId == null) {
        // Insert new item
        resultId = await DataBaseHelper.instance.insertWishlist(item);
        item.id = resultId; // Set the generated ID
        Debug.printLog("✅ Wishlist item added with ID: $resultId");
      } else {
        // Update existing item
        await DataBaseHelper.instance.updateWishlistItem(item);
        Debug.printLog("✅ Wishlist item updated: ${item.id}");
      }

      // Sync to Firestore
      try {
        await FireStoreHelper().addOrUpdateWishlistItem(item);
        Debug.printLog("✅ Wishlist item synced to Firestore");
      } catch (e) {
        Debug.printLog("❌ Firestore sync failed: $e");
        // Continue execution - local data is saved
      }

      // Reload the list and close dialog
      await loadWishlist();
      Get.back();

      Get.snackbar(
        'Success',
        editingItemId == null ? 'Item added successfully' : 'Item updated successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
      );

    } catch (e) {
      Debug.printLog("❌ Error saving wishlist item: $e");
      Get.snackbar(
        'Error',
        'Failed to save item. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isShowProgress = false;
      update([Constant.idProVersionProgress]);
    }
  }

  Future<void> loadWishlist() async {
    final items = await DataBaseHelper.instance.getWishlistItems();
    wishlist.clear();
    wishlist.addAll(items);
    update();
  }


  Future<void> deleteWishlistItem(int id) async {
    await DataBaseHelper.instance.deleteWishlistItem(id);
    await loadWishlist();
  }


  /// ✅ NEW METHOD: Handle wishlist item fulfillment
  Future<void> toggleWishlistFulfillment(WishlistModel item, bool newValue) async {
    try {
      isShowProgress = true;
      update([Constant.idProVersionProgress]);

      if (newValue) {
        // ✅ User is marking as FULFILLED - this is a purchase
        final now = DateTime.now();
        final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

        // Update wishlist item with fulfillment details
        item.isFulfilled = true;
        item.fulfilledDate = now.toIso8601String();
        item.monthKey = monthKey;

        // Save to database
        await DataBaseHelper.instance.updateWishlistItem(item);

        // Sync to Firestore
        await FireStoreHelper().addOrUpdateWishlistItem(item);

        // ✅ OPTIONAL: Add to current month's grocery list for tracking
        // This creates a record in GroceryTable so it appears in grocery history
        final groceryItem = GroceryItemModel(
          name: item.name,
          quantity: '1', // Default quantity
          cost: item.cost,
          category: 'Wishlist', // Special category to identify wishlist purchases
          monthKey: monthKey,
          isPurchased: true, // Already purchased
          isPredicted: false,
          isSynced: false,
        );

        final insertedId = await DataBaseHelper.instance.insertGroceryItem(groceryItem);
        groceryItem.id = insertedId;

        // Sync grocery item to Firestore
        await FireStoreHelper().addOrUpdateGroceryItem(groceryItem);

        Debug.printLog("✅ Wishlist fulfilled & added to grocery: ${item.name}");

        Get.snackbar(
          'Success! 🎉',
          '${item.name} marked as fulfilled! PKR ${item.cost} added to expenses.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );

      } else {
        // ✅ User is UN-MARKING - reverse the fulfillment
        item.isFulfilled = false;
        item.fulfilledDate = null;
        item.monthKey = null;

        await DataBaseHelper.instance.updateWishlistItem(item);
        await FireStoreHelper().addOrUpdateWishlistItem(item);

        Debug.printLog("⏪ Wishlist fulfillment reversed: ${item.name}");
      }

      // Reload wishlist
      await loadWishlist();

      // ✅ Trigger updates in HomeController - using YOUR actual method names
      try {
        if (Get.isRegistered<HomeController>()) {
          final homeController = Get.find<HomeController>();
          await homeController.loadCurrentMonthSummary(); // ✅ YOUR actual method
        }
      } catch (e) {
        Debug.printLog("⚠️ Could not refresh HomeController: $e");
      }

      // ✅ Trigger updates in SummaryLogic - using YOUR actual method names
      try {
        if (Get.isRegistered<SummaryLogic>()) {
          final summaryLogic = Get.find<SummaryLogic>();
          await summaryLogic.calculateMonthlySummary(); // ✅ YOUR actual method
          await summaryLogic.analyzeWishlistFulfillment(); // ✅ YOUR actual method
        }
      } catch (e) {
        Debug.printLog("⚠️ Could not refresh SummaryLogic: $e");
      }

    } catch (e) {
      Debug.printLog("❌ Error toggling wishlist fulfillment: $e");
      Get.snackbar(
        'Error',
        'Failed to update wishlist item',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isShowProgress = false;
      update([Constant.idProVersionProgress]);
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    costController.dispose();
    super.onClose();
  }
}
