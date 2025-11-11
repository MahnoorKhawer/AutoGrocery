import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/database/helper/database_helper.dart';
import 'package:grocer_ai/database/helper/firestore_helper.dart';
import 'package:grocer_ai/database/tables/grocery_item_table.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/services/ai_price_prediction_service.dart';
import 'package:grocer_ai/utils/debug.dart';

import '../dashboard/grocery/grocery_logic.dart';
import '../dashboard/home/home_controller.dart';
import '../dashboard/main/dashboard_logic.dart';

class PendingItem {
  final int id;
  final String name;
  final String quantity;
  String cost; // ✅ Changed from final to mutable
  final String category;
  bool isChecked;

  PendingItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.cost,
    required this.category,
    required this.isChecked,
  });
}

class MonthlyListConfirmationLogic extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isConfirming = false.obs;

  String monthKey = '';
  DateTime? generatedAt;
  final RxList<PendingItem> items = <PendingItem>[].obs;

  final _aiService = AiPricePredictionService();

  @override
  void onInit() {
    super.onInit();
    monthKey = Get.parameters['monthKey'] ?? '';
    loadPendingList();
  }

  Future<void> loadPendingList() async {
    try {
      isLoading.value = true;

      final data = await DataBaseHelper.instance.getPendingMonthlyList(
        monthKey,
      );

      if (data != null) {
        final bool isAlreadyConfirmed = data['isConfirmed'] == 1;

        if (isAlreadyConfirmed) {
          Debug.printLog("⚠️ List already confirmed for: $monthKey");
          Get.back();
          Get.snackbar(
            'Already Confirmed',
            'This list has already been confirmed and added to your grocery list',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 3),
          );
          return;
        }

        generatedAt = DateTime.parse(data['generatedAt']);

        final itemsList = data['items'] as List<Map<String, dynamic>>;
        items.value = itemsList
            .map(
              (itemMap) => PendingItem(
                id: itemMap['id'],
                name: itemMap['name'],
                quantity: itemMap['quantity'],
                cost: itemMap['cost'],
                category: itemMap['category'],
                isChecked: itemMap['isChecked'] == 1,
              ),
            )
            .toList();

        Debug.printLog("✅ Loaded pending list: ${items.length} items");
      } else {
        Debug.printLog("⚠️ No pending list found for: $monthKey");
        Get.back();
        Get.snackbar(
          'No List Found',
          'No pending monthly list available',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Debug.printLog("❌ Error loading pending list: $e");
      Get.snackbar(
        'Error',
        'Failed to load pending list',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void toggleItem(int itemId) {
    final index = items.indexWhere((item) => item.id == itemId);
    if (index != -1) {
      items[index].isChecked = !items[index].isChecked;
      items.refresh();
    }
  }

  // ✅ Add missing getters for UI
  int get checkedItemsCount => items.where((item) => item.isChecked).length;

  double get totalEstimatedCost {
    return items.where((item) => item.isChecked).fold(0.0, (sum, item) {
      return sum + (double.tryParse(item.cost) ?? 0.0);
    });
  }


  Future<void> confirmList() async {
    try {
      isConfirming.value = true;

      final checkedItems = items.where((item) => item.isChecked).toList();

      if (checkedItems.isEmpty) {
        Get.snackbar(
          'No Items Selected',
          'Please select at least one item',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        isConfirming.value = false;
        return;
      }

      Debug.printLog("🔄 Starting list confirmation for $monthKey");

      // Predict prices using AI
      for (var item in checkedItems) {
        try {
          final prediction = await _aiService.predictPrice(
            item.name,
            category: item.category,
            quantity: item.quantity,
          );

          if (prediction != null && prediction.predictedPrice > 0) {
            item.cost = prediction.predictedPrice.toStringAsFixed(2);
            Debug.printLog(
              "🤖 AI predicted price for ${item.name}: PKR ${item.cost}",
            );
          }
        } catch (e) {
          Debug.printLog("⚠️ AI prediction failed for ${item.name}: $e");
        }
      }

      // Convert to GroceryItemModel and save
      for (final item in checkedItems) {
        final groceryItem = GroceryItemModel(
          name: item.name,
          quantity: item.quantity,
          cost: item.cost,
          category: item.category,
          monthKey: monthKey,
          isPurchased: false,
          isPredicted: true,
          isSynced: false,
        );

        final insertedId = await DataBaseHelper.instance.insertGroceryItem(
          groceryItem,
        );
        groceryItem.id = insertedId;

        Debug.printLog("✅ Saved item: ${groceryItem.name} to $monthKey");

        // Sync to Firestore (optional - commented out as per your code)
        // try {
        //   await FireStoreHelper().addOrUpdateGroceryItem(groceryItem);
        // } catch (e) {
        //   Debug.printLog('❌ Firestore sync failed: $e');
        // }
      }

      // ✅ Mark as confirmed in database
      await DataBaseHelper.instance.markListAsConfirmed(monthKey);
      await DataBaseHelper.instance.updateListGenerationConfirmation(monthKey);

      Debug.printLog("✅ Confirmed ${checkedItems.length} items for $monthKey");

      // ✅ CRITICAL: Navigate back to dashboard first
      Get.until((route) => route.settings.name == AppRoutes.dashboard);

      // ✅ CRITICAL: Switch to Grocery tab
      if (Get.isRegistered<DashboardLogic>()) {
        final dashboardLogic = Get.find<DashboardLogic>();
        dashboardLogic.changeTab(1); // Index 1 = Grocery tab
        Debug.printLog("✅ Switched to Grocery tab");
      }

      // ✅ CRITICAL: Update grocery logic to show the new month and reload
      if (Get.isRegistered<GroceryLogic>()) {
        final groceryLogic = Get.find<GroceryLogic>();

        // Update selected month to the confirmed month
        groceryLogic.selectedMonthKey.value = monthKey;
        Debug.printLog("✅ Updated selected month to: $monthKey");

        // Reinitialize month options to include the new month
        await groceryLogic.initMonthOptions();
        Debug.printLog("✅ Reinitialized month options");

        // Load items for the new month
        await groceryLogic.loadGroceryItems();
        Debug.printLog("✅ Loaded grocery items for $monthKey");

        // Force UI update
        groceryLogic.update();
      }

      // ✅ Refresh home screen
      if (Get.isRegistered<HomeController>()) {
        final homeController = Get.find<HomeController>();
        await homeController.refreshHomeScreen();
        Debug.printLog("✅ Refreshed home screen");
      }

      // Success message
      Get.snackbar(
        'List Confirmed! ✅',
        '${checkedItems.length} items added to $monthKey grocery list',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    } catch (e) {
      Debug.printLog("❌ Error confirming list: $e");
      Get.snackbar(
        'Error',
        'Failed to confirm list. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isConfirming.value = false;
    }
  }


  // Future<void> confirmList() async {
  //   try {
  //     isConfirming.value = true;
  //
  //     final checkedItems = items.where((item) => item.isChecked).toList();
  //
  //     if (checkedItems.isEmpty) {
  //       Get.snackbar(
  //         'No Items Selected',
  //         'Please select at least one item',
  //         snackPosition: SnackPosition.BOTTOM,
  //         backgroundColor: Colors.orange,
  //         colorText: Colors.white,
  //       );
  //       isConfirming.value = false;
  //       return;
  //     }
  //
  //     // Predict prices using AI
  //     for (var item in checkedItems) {
  //       try {
  //         final prediction = await _aiService.predictPrice(
  //           item.name,
  //           category: item.category,
  //           quantity: item.quantity,
  //         );
  //
  //         if (prediction != null && prediction.predictedPrice > 0) {
  //           item.cost = prediction.predictedPrice.toStringAsFixed(2);
  //           Debug.printLog(
  //             "🤖 AI predicted price for ${item.name}: PKR ${item.cost}",
  //           );
  //         }
  //       } catch (e) {
  //         Debug.printLog("⚠️ AI prediction failed for ${item.name}: $e");
  //       }
  //     }
  //
  //     // Convert to GroceryItemModel and save
  //     for (final item in checkedItems) {
  //       final groceryItem = GroceryItemModel(
  //         name: item.name,
  //         quantity: item.quantity,
  //         cost: item.cost,
  //         category: item.category,
  //         monthKey: monthKey,
  //         isPurchased: false,
  //         isPredicted: true,
  //         isSynced: false,
  //       );
  //
  //       final insertedId = await DataBaseHelper.instance.insertGroceryItem(
  //         groceryItem,
  //       );
  //       groceryItem.id = insertedId;
  //
  //       // Sync to Firestore
  //       // try {
  //       //   await FireStoreHelper().addOrUpdateGroceryItem(groceryItem);
  //       //   Debug.printLog(
  //       //     "✅ Synced grocery item to Firebase: ${groceryItem.name}",
  //       //   );
  //       // } catch (e) {
  //       //   Debug.printLog('❌ Firestore sync failed: $e');
  //       // }
  //     }
  //
  //     // ✅ Mark as confirmed in database
  //     await DataBaseHelper.instance.markListAsConfirmed(monthKey);
  //     await DataBaseHelper.instance.updateListGenerationConfirmation(monthKey);
  //
  //     Debug.printLog("✅ Confirmed ${checkedItems.length} items for $monthKey");
  //
  //     // ✅ CRITICAL FIX: Refresh home screen and navigate properly
  //     if (Get.isRegistered<HomeController>()) {
  //       final homeController = Get.find<HomeController>();
  //       await homeController.refreshHomeScreen();
  //     }
  //
  //     // ✅ NEW: Navigate back to dashboard without destroying controllers
  //     Get.until((route) => route.settings.name == AppRoutes.dashboard);
  //
  //     // Switch to Grocery tab and reload items
  //     if (Get.isRegistered<DashboardLogic>()) {
  //       final dashboardLogic = Get.find<DashboardLogic>();
  //       dashboardLogic.changeTab(1); // Index 1 = Grocery tab
  //     }
  //
  //     // Reload grocery items if controller exists
  //     if (Get.isRegistered<GroceryLogic>()) {
  //       final groceryLogic = Get.find<GroceryLogic>();
  //       await groceryLogic.loadGroceryItems();
  //     }
  //
  //     Get.snackbar(
  //       'List Confirmed! ✅',
  //       '${checkedItems.length} items added to your grocery list',
  //       backgroundColor: Colors.green,
  //       colorText: Colors.white,
  //       duration: const Duration(seconds: 3),
  //     );
  //   } catch (e) {
  //     Debug.printLog("❌ Error confirming list: $e");
  //     Get.snackbar(
  //       'Error',
  //       'Failed to confirm list. Please try again.',
  //       backgroundColor: Colors.red,
  //       colorText: Colors.white,
  //     );
  //   } finally {
  //     isConfirming.value = false;
  //   }
  // }
  // Future<void> confirmList() async {
  //   try {
  //     isConfirming.value = true;
  //
  //     final checkedItems = items.where((item) => item.isChecked).toList();
  //
  //     if (checkedItems.isEmpty) {
  //       Get.snackbar(
  //         'No Items Selected',
  //         'Please select at least one item',
  //         snackPosition: SnackPosition.BOTTOM,
  //         backgroundColor: Colors.orange,
  //         colorText: Colors.white,
  //       );
  //       isConfirming.value = false;
  //       return;
  //     }
  //
  //     // Predict prices using AI
  //     for (var item in checkedItems) {
  //       try {
  //         final prediction = await _aiService.predictPrice(
  //           item.name,
  //           category: item.category,
  //           quantity: item.quantity,
  //         );
  //
  //         if (prediction != null && prediction.predictedPrice > 0) {
  //           item.cost = prediction.predictedPrice.toStringAsFixed(2);
  //           Debug.printLog(
  //             "🤖 AI predicted price for ${item.name}: PKR ${item.cost}",
  //           );
  //         }
  //       } catch (e) {
  //         Debug.printLog("⚠️ AI prediction failed for ${item.name}: $e");
  //       }
  //     }
  //
  //     // Convert to GroceryItemModel and save
  //     for (final item in checkedItems) {
  //       final groceryItem = GroceryItemModel(
  //         name: item.name,
  //         quantity: item.quantity,
  //         cost: item.cost,
  //         category: item.category,
  //         monthKey: monthKey,
  //         isPurchased: false,
  //         isPredicted: true,
  //         isSynced: false,
  //       );
  //
  //       final insertedId = await DataBaseHelper.instance.insertGroceryItem(
  //         groceryItem,
  //       );
  //       groceryItem.id = insertedId;
  //
  //       // Sync to Firestore
  //       try {
  //         await FireStoreHelper().addOrUpdateGroceryItem(groceryItem);
  //         Debug.printLog(
  //           "✅ Synced grocery item to Firebase: ${groceryItem.name}",
  //         );
  //       } catch (e) {
  //         Debug.printLog('❌ Firestore sync failed: $e');
  //       }
  //     }
  //
  //     // ✅ CRITICAL: Mark as confirmed in database
  //     await DataBaseHelper.instance.markListAsConfirmed(monthKey);
  //
  //     // ✅ CRITICAL: Update the generation status to mark as confirmed
  //     await DataBaseHelper.instance.updateListGenerationConfirmation(monthKey);
  //
  //     // Sync confirmation status to Firebase
  //     //TODO:sync to firebase -- keep as it, not needed yet
  //     // try {
  //     //   await FireStoreHelper().syncPendingListConfirmation(monthKey);
  //     // } catch (e) {
  //     //   Debug.printLog("❌ Failed to sync confirmation to Firebase: $e");
  //     // }
  //
  //     Debug.printLog("✅ Confirmed ${checkedItems.length} items for $monthKey");
  //
  //     // ✅ CRITICAL: Refresh home screen to reflect confirmed items
  //     // Get home controller and refresh it
  //     if (Get.isRegistered<HomeController>()) {
  //       final homeController = Get.find<HomeController>();
  //       await homeController.refreshHomeScreen();
  //     }
  //
  //     Get.offAllNamed(AppRoutes.dashboard);
  //
  //     Get.snackbar(
  //       'List Confirmed! ✅',
  //       '${checkedItems.length} items added to your grocery list',
  //       backgroundColor: Colors.green,
  //       colorText: Colors.white,
  //       duration: const Duration(seconds: 3),
  //     );
  //   } catch (e) {
  //     Debug.printLog("❌ Error confirming list: $e");
  //     Get.snackbar(
  //       'Error',
  //       'Failed to confirm list. Please try again.',
  //       backgroundColor: Colors.red,
  //       colorText: Colors.white,
  //     );
  //   } finally {
  //     isConfirming.value = false;
  //   }
  // }

// ✅ CRITICAL UPDATE to discardList method:

  Future<void> discardList() async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Discard List?'),
        content: const Text(
          'Are you sure you want to discard this generated list? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        isLoading.value = true;

        await DataBaseHelper.instance.deletePendingList(monthKey);
        await DataBaseHelper.instance.clearGenerationStatus(monthKey);

        Debug.printLog("🗑️ Discarded list and cleared generation status for: $monthKey");

        // ✅ Refresh home screen
        if (Get.isRegistered<HomeController>()) {
          final homeController = Get.find<HomeController>();
          await homeController.refreshHomeScreen();
        }

        // ✅ Navigate back properly
        Get.until((route) => route.settings.name == AppRoutes.dashboard);

        Get.snackbar(
          'List Discarded',
          'The generated list has been discarded. You can generate a new one anytime.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.grey[700],
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      } catch (e) {
        Debug.printLog("❌ Error discarding list: $e");
        Get.snackbar(
          'Error',
          'Failed to discard list. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      } finally {
        isLoading.value = false;
      }
    }
  }

//   Future<void> discardList() async {
//     final result = await Get.dialog<bool>(
//       AlertDialog(
//         title: const Text('Discard List?'),
//         content: const Text(
//           'Are you sure you want to discard this generated list? This action cannot be undone.',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Get.back(result: false),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () => Get.back(result: true),
//             style: TextButton.styleFrom(foregroundColor: Colors.red),
//             child: const Text('Discard'),
//           ),
//         ],
//       ),
//     );
//
//     if (result == true) {
//       try {
//         isLoading.value = true;
//
//         // Delete the pending list
//         await DataBaseHelper.instance.deletePendingList(monthKey);
//
//         // ✅ CRITICAL: Clear generation status to allow regeneration
//         await DataBaseHelper.instance.clearGenerationStatus(monthKey);
//
//         Debug.printLog("🗑️ Discarded list and cleared generation status for: $monthKey");
//
//         // ✅ CRITICAL: Refresh home screen
//         if (Get.isRegistered<HomeController>()) {
//           final homeController = Get.find<HomeController>();
//           await homeController.refreshHomeScreen();
//         }
//
//         Get.back();
//
//         Get.snackbar(
//           'List Discarded',
//           'The generated list has been discarded. You can generate a new one anytime.',
//           snackPosition: SnackPosition.BOTTOM,
//           backgroundColor: Colors.grey[700],
//           colorText: Colors.white,
//           duration: const Duration(seconds: 3),
//         );
//       } catch (e) {
//         Debug.printLog("❌ Error discarding list: $e");
//         Get.snackbar(
//           'Error',
//           'Failed to discard list. Please try again.',
//           snackPosition: SnackPosition.BOTTOM,
//           backgroundColor: Colors.red,
//           colorText: Colors.white,
//         );
//       } finally {
//         isLoading.value = false;
//       }
//     }
//   }
}
