import 'package:get/get.dart';

import 'package:flutter/material.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/utils.dart';
import 'package:intl/intl.dart';

import '../../../database/helper/database_helper.dart';
import '../../../database/helper/firestore_helper.dart';

import '../../../database/tables/grocery_item_table.dart';
import '../../../services/ai_price_prediction_service.dart';
import '../../../utils/constant.dart';
import '../../../utils/debug.dart';
import '../../../utils/sizer_utils.dart';
import 'grocery_view.dart';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:grocer_ai/utils/utils.dart';
import 'package:intl/intl.dart';

import '../../../database/helper/database_helper.dart';
import '../../../database/helper/firestore_helper.dart';
import '../../../database/tables/grocery_item_table.dart';
import '../../../utils/constant.dart';
import 'grocery_view.dart';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:grocer_ai/utils/utils.dart';
import 'package:intl/intl.dart';

import '../../../database/helper/database_helper.dart';
import '../../../database/helper/firestore_helper.dart';
import '../../../database/tables/grocery_item_table.dart';
import '../../../utils/constant.dart';
import '../../../utils/debug.dart';
import '../../../services/ai_price_prediction_service.dart';

class GroceryLogic extends GetxController {
  // Reactive state management
  final RxList<GroceryItemModel> groceryList = <GroceryItemModel>[].obs;
  final RxBool isShowProgress = false.obs;
  final RxList<String> monthOptions = <String>[].obs;
  final RxString selectedMonthKey = DateFormat(
    'yyyy-MM',
  ).format(DateTime.now()).obs;

  // Controllers
  final nameController = TextEditingController();
  final quantityController = TextEditingController();
  final costController = TextEditingController();
  final categoryController = TextEditingController();

  // AI Price Prediction
  final _aiService = AiPricePredictionService();
  final RxBool isAiInitialized = false.obs;
  final RxBool isPredictingPrice = false.obs;

  // Dropdown options based on your dataset
  final List<String> categoryOptions = [
    'grains',
    'staples',
    'oils',
    'dairy',
    'meat',
    'vegetable',
    'herbs',
    'fruit',
    'snacks',
    'beverage',
    'legumes',
    'bakery',
    'condiment',
    'sweets',
    'frozen',
    'household',
    'personal',
    'baby',
    'health',
  ];

  final List<String> quantityOptions = [
    '1 kg',
    '2 kg',
    '5 kg',
    '1 liter',
    '2 liter',
    '1 dozen',
    '2 dozen',
    '1 pack',
    '2 pack',
    '1 piece',
    '2 piece',
    '500g',
    '250g',
    '1 bunch',
    '2 bunch',
    '1 bottle',
    '1 jar',
    '1 tube',
    '1 cylinder',
  ];

  int? editingId;
  bool isEditMode = false;

  // Update your computed properties in grocery_logic.dart for better clarity

  // CLEARER COMPUTED PROPERTIES with better naming and logic

  // Total estimated cost (all items in the list - predicted + actual)
  double get totalEstimatedCost {
    return groceryList.fold(0.0, (sum, item) {
      final cost = double.tryParse(item.cost) ?? 0.0;
      return sum + cost;
    });
  }

  // Actually spent money (only purchased items with actual costs)
  double get actualSpentCost {
    return groceryList.where((item) => item.isPurchased == true).fold(0.0, (
      sum,
      item,
    ) {
      final cost = double.tryParse(item.cost) ?? 0.0;
      return sum + cost;
    });
  }

  // Remaining budget (estimated cost of unpurchased items)
  double get remainingBudgetCost {
    return groceryList.where((item) => item.isPurchased != true).fold(0.0, (
      sum,
      item,
    ) {
      final cost = double.tryParse(item.cost) ?? 0.0;
      return sum + cost;
    });
  }

  // OLD PROPERTIES - Keep for backward compatibility but rename for clarity
  double get totalCost => totalEstimatedCost;

  double get purchasedCost => actualSpentCost;

  double get remainingCost => remainingBudgetCost;

  // Item counts (these are already clear)
  int get totalItems => groceryList.length;

  int get purchasedItems =>
      groceryList.where((item) => item.isPurchased == true).length;

  int get remainingItems =>
      groceryList.where((item) => item.isPurchased != true).length;

  int get predictedItems =>
      groceryList.where((item) => item.isPredicted == true).length;

  // Add method to get month display name
  String getMonthDisplayName(String monthKey) {
    try {
      final date = DateFormat('yyyy-MM').parse(monthKey);
      return DateFormat('MMM yyyy').format(date);
    } catch (e) {
      return monthKey;
    }
  }

  @override
  Future<void> onInit() async {
    super.onInit();
    await _initializeController();
  }

  //search
  // Search functionality
  List<GroceryItemModel> searchItems(String query) {
    if (query.isEmpty) return groceryList;

    final lowercaseQuery = query.toLowerCase();
    return groceryList.where((item) {
      return item.name.toLowerCase().contains(lowercaseQuery) ||
          item.category.toLowerCase().contains(lowercaseQuery) ||
          item.quantity.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  // Also add this helper function for better search results
  Map<String, List<GroceryItemModel>> get itemsByCategory {
    final Map<String, List<GroceryItemModel>> categorized = {};

    for (final item in groceryList) {
      final category = item.category.isEmpty ? 'General' : item.category;
      categorized.putIfAbsent(category, () => []).add(item);
    }

    return categorized;
  }

  //

  Future<void> _initializeController() async {
    try {
      await initMonthOptions();
      await _initializeAiService();
      await loadGroceryItems();
    } catch (e) {
      _handleError('Failed to initialize grocery controller', e);
    }
  }

  // Initialize AI service
  Future<void> _initializeAiService() async {
    try {
      Debug.printLog("🤖 Initializing AI service in Grocery Controller...");
      await _aiService.initialize();
      isAiInitialized.value = _aiService.isReady;
      Debug.printLog("✅ AI service ready: ${isAiInitialized.value}");
    } catch (e) {
      Debug.printLog("❌ Failed to initialize AI service: $e");
      isAiInitialized.value = false;
    }
  }

  void openGroceryDialog({GroceryItemModel? item}) {
    isEditMode = item != null;
    _populateFormFields(item);
    _showBottomSheetDialog(item != null);
  }

  void _populateFormFields(GroceryItemModel? item) {
    if (item != null) {
      editingId = item.id;
      nameController.text = item.name;
      quantityController.text = item.quantity;
      costController.text = item.cost;
      categoryController.text = item.category;
    } else {
      editingId = null;
      _clearFormFields();
    }
  }

  void _clearFormFields() {
    nameController.clear();
    quantityController.clear();
    costController.clear();
    categoryController.clear();
  }

  void _showBottomSheetDialog(bool isEdit) {
    showModalBottomSheet(
      isScrollControlled: true,
      context: Get.context!,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          GroceryBottomSheetDialog(isEdit: isEdit, onSave: saveItem),
    );
  }

  Future<void> saveItem() async {
    if (!_validateFormFields()) {
      Get.snackbar(
        'Validation Error',
        'Please fill in all required fields',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    try {
      await _performSaveOperation();
      Get.back();
      Get.snackbar(
        'Success',
        editingId == null
            ? 'Item added successfully'
            : 'Item updated successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
      );
    } catch (e) {
      _handleError('Failed to save item', e);
    }
  }

  // Enhanced save operation with AI prediction for new items
  Future<void> _performSaveOperation() async {
    _setLoadingState(true);

    try {
      String finalCost = costController.text.trim();

      // Store the user's selected category before prediction
      final userSelectedCategory = categoryController.text.trim();

      // **FIX: Re-predict price when quantity changes in BOTH edit and add modes**
      final shouldPredictPrice = isAiInitialized.value &&
          (finalCost.isEmpty || finalCost == '0' ||
              (isEditMode && editingId != null && _hasQuantityChanged()));

      if (shouldPredictPrice) {
        Debug.printLog("🤖 ${isEditMode ? 'Re-' : 'Auto-'}predicting price...");

        final result = await _aiService.predictPrice(
          nameController.text.trim(),
          category: userSelectedCategory, // Use user's category
          quantity: quantityController.text.trim(),
        );

        if (result != null) {
          finalCost = result.predictedPrice.toStringAsFixed(0);
          Debug.printLog("✅ ${isEditMode ? 'Re-predicted' : 'Auto-predicted'} price: PKR $finalCost");

          // ✅ ONLY use AI's suggested category if user hasn't selected one
          if (userSelectedCategory.isEmpty && result.suggestedCategory.isNotEmpty) {
            categoryController.text = result.suggestedCategory;
            Debug.printLog("✅ Auto-filled category: ${result.suggestedCategory}");
          } else {
            Debug.printLog("✅ Keeping user's category: $userSelectedCategory");
          }
        }
      }

      final groceryItem = GroceryItemModel(
        id: editingId,
        name: nameController.text.trim(),
        quantity: quantityController.text.trim(),
        cost: finalCost.isEmpty ? '0' : finalCost,
        category: categoryController.text.trim(), // Use the final category value
        monthKey: selectedMonthKey.value,
        isPurchased: editingId != null
            ? groceryList.firstWhere((item) => item.id == editingId).isPurchased
            : false,
        isPredicted: finalCost.isNotEmpty && finalCost != '0',
      );

      // Rest of the code remains the same...
      if (editingId == null) {
        final insertedId = await DataBaseHelper.instance.insertGroceryItem(groceryItem);
        groceryItem.id = insertedId;
      } else {
        await DataBaseHelper.instance.updateGroceryItem(groceryItem);
      }

      try {
        await FireStoreHelper().addOrUpdateGroceryItem(groceryItem);
      } catch (e) {
        Debug.printLog('Firestore sync failed: $e');
      }

      await loadGroceryItems();
      _clearFormFields();
    } catch (e) {
      _handleError('Failed to save grocery item', e);
    } finally {
      _setLoadingState(false);
    }
  }
  // Future<void> _performSaveOperation() async {
  //   _setLoadingState(true);
  //
  //   try {
  //     String finalCost = costController.text.trim();
  //
  //     // **FIX: Re-predict price when quantity changes in BOTH edit and add modes**
  //     final shouldPredictPrice = isAiInitialized.value &&
  //         (finalCost.isEmpty || finalCost == '0' ||
  //             (isEditMode && editingId != null && _hasQuantityChanged()));
  //
  //     if (shouldPredictPrice) {
  //       Debug.printLog("🤖 ${isEditMode ? 'Re-' : 'Auto-'}predicting price...");
  //
  //       final result = await _aiService.predictPrice(
  //         nameController.text.trim(),
  //         category: categoryController.text.trim(),
  //         quantity: quantityController.text.trim(),
  //       );
  //
  //       if (result != null) {
  //         finalCost = result.predictedPrice.toStringAsFixed(0);
  //         Debug.printLog("✅ ${isEditMode ? 'Re-predicted' : 'Auto-predicted'} price: PKR $finalCost");
  //
  //         if (result.suggestedCategory.isNotEmpty) {
  //           categoryController.text = result.suggestedCategory;
  //         }
  //       }
  //     }
  //
  //     final groceryItem = GroceryItemModel(
  //       id: editingId,
  //       name: nameController.text.trim(),
  //       quantity: quantityController.text.trim(),
  //       cost: finalCost.isEmpty ? '0' : finalCost,
  //       category: categoryController.text.trim(),
  //       monthKey: selectedMonthKey.value,
  //       isPurchased: editingId != null
  //           ? groceryList.firstWhere((item) => item.id == editingId).isPurchased
  //           : false,
  //       isPredicted: finalCost.isNotEmpty && finalCost != '0',
  //     );
  //
  //     // Rest of the code remains the same...
  //     if (editingId == null) {
  //       final insertedId = await DataBaseHelper.instance.insertGroceryItem(groceryItem);
  //       groceryItem.id = insertedId;
  //     } else {
  //       await DataBaseHelper.instance.updateGroceryItem(groceryItem);
  //     }
  //
  //     try {
  //       await FireStoreHelper().addOrUpdateGroceryItem(groceryItem);
  //     } catch (e) {
  //       Debug.printLog('Firestore sync failed: $e');
  //     }
  //
  //     await loadGroceryItems();
  //     _clearFormFields();
  //   } catch (e) {
  //     _handleError('Failed to save grocery item', e);
  //   } finally {
  //     _setLoadingState(false);
  //   }
  // }

// **ADD THIS NEW HELPER METHOD**
  bool _hasQuantityChanged() {
    if (editingId == null) return false;

    final originalItem = groceryList.firstWhere(
          (item) => item.id == editingId,
      orElse: () => GroceryItemModel(
        name: '',
        quantity: '',
        cost: '0',
        category: '',
        monthKey: '',
      ),
    );

    return originalItem.quantity != quantityController.text.trim();
  }

  // AI-powered price prediction (with UI feedback)
  // Enhanced AI-powered price prediction with better validation
  Future<void> predictItemPrice() async {
    if (!isAiInitialized.value) {
      Get.snackbar(
        'AI Service',
        'AI price prediction is not available',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    final itemName = nameController.text.trim();
    if (itemName.isEmpty) {
      Get.snackbar(
        'Input Required',
        'Please enter item name first',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    try {
      isPredictingPrice.value = true;

      final result = await _aiService.predictPrice(
        itemName,
        category: categoryController.text.trim(),
        quantity: quantityController.text.trim().isNotEmpty
            ? quantityController.text.trim()
            : '1 kg',
      );

      if (result != null) {
        // Set the predicted price
        costController.text = result.predictedPrice.toStringAsFixed(0);

        // Auto-suggest better category if needed
        if (categoryController.text.trim().isEmpty ||
            categoryController.text.trim() != result.suggestedCategory) {
          categoryController.text = result.suggestedCategory;
        }

        // Show success with details
        String message =
            'Predicted: PKR ${result.predictedPrice.toStringAsFixed(0)}';
        if (result.matchedItem != itemName) {
          message += '\nMatched with: ${result.matchedItem}';
        }

        Get.snackbar(
          'AI Prediction Success',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );

        // Show quantity warning if exists
        if (result.quantityWarning != null) {
          Future.delayed(const Duration(seconds: 3), () {
            Get.snackbar(
              'Quantity Notice',
              result.quantityWarning!,
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.orange.withOpacity(0.8),
              colorText: Colors.white,
              duration: const Duration(seconds: 4),
            );
          });
        }
      } else {
        Get.snackbar(
          'Prediction Failed',
          'Could not predict price for this item. Please enter manually.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Debug.printLog("Error in price prediction: $e");
      Get.snackbar(
        'Error',
        'Failed to predict price. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isPredictingPrice.value = false;
    }
  }

  void onItemNameChanged(String itemName) {
    if (itemName.isEmpty || !isAiInitialized.value) return;

    // ✅ ONLY auto-suggest if category field is currently empty
    if (categoryController.text.trim().isEmpty) {
      final suggestedCategory = _aiService.getAutoSuggestedCategory(itemName);
      if (suggestedCategory.isNotEmpty) {
        categoryController.text = suggestedCategory;
        update();
      }
    }

    // Update quantity options based on item
    _updateQuantityOptionsForItem(itemName);
  }

  // void onItemNameChanged(String itemName) {
  //   if (itemName.isEmpty || !isAiInitialized.value) return;
  //
  //   final suggestedCategory = _aiService.getAutoSuggestedCategory(itemName);
  //   if (suggestedCategory.isNotEmpty) {
  //     // Remove the isEmpty condition
  //     categoryController.text = suggestedCategory;
  //     update(); // Refresh UI to show auto-suggested category
  //   }
  //
  //   // Update quantity options based on item
  //   _updateQuantityOptionsForItem(itemName);
  // }

  void _updateQuantityOptionsForItem(String itemName) {
    if (!isAiInitialized.value) return;

    final validOptions = _aiService.getValidQuantityOptions(itemName);
    if (validOptions.isNotEmpty) {
      // Replace quantity options with item-specific ones
      final originalOptions = List<String>.from(quantityOptions);
      quantityOptions.clear();
      quantityOptions.addAll(validOptions);

      // If current quantity is not valid for this item, suggest a better one
      if (quantityController.text.isNotEmpty &&
          !validOptions.any(
            (option) => option.toLowerCase().contains(
              quantityController.text.toLowerCase(),
            ),
          )) {
        // Auto-suggest first valid option
        quantityController.text = validOptions.first;

        Get.snackbar(
          'Quantity Updated',
          'Suggested ${validOptions.first} for $itemName',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.blue.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }

      update(); // Refresh UI
    }
  }

  // Enhanced item suggestions with better AI integration
  List<String> getItemSuggestions(String partialName) {
    if (!isAiInitialized.value || partialName.length < 2) return [];
    return _aiService.getSuggestions(partialName, limit: 5);
  }

  // Validate form fields with enhanced checking
  bool _validateFormFields() {
    final itemName = nameController.text.trim();
    final quantity = quantityController.text.trim();
    final category = categoryController.text.trim();

    if (itemName.isEmpty || quantity.isEmpty || category.isEmpty) {
      return false;
    }

    // Enhanced validation: check if quantity makes sense for the item
    if (isAiInitialized.value) {
      final validOptions = _aiService.getValidQuantityOptions(itemName);
      if (validOptions.isNotEmpty) {
        final qtyLower = quantity.toLowerCase();
        bool isValidQuantity = validOptions.any(
          (option) =>
              option.toLowerCase().contains(qtyLower) ||
              qtyLower.contains(option.split(' ').last.toLowerCase()),
        );

        if (!isValidQuantity) {
          Get.snackbar(
            'Invalid Quantity',
            'Please select a valid quantity for $itemName',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange.withOpacity(0.8),
            colorText: Colors.white,
          );
          return false;
        }
      }
    }

    return true;
  }


  Future<void> deleteItem(int id) async {
    try {
      final confirmed = await _showDeleteConfirmation();
      if (!confirmed) return;

      _setLoadingState(true);

      await DataBaseHelper.instance.deleteGroceryItem(id);

      try {
        await FireStoreHelper().deleteGroceryItem(id);
      } catch (e) {
        debugPrint('Firestore delete failed: $e');
      }

      await loadGroceryItems();
      _setLoadingState(false);

      Get.snackbar(
        'Deleted',
        'Item deleted successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.withOpacity(0.8),
        colorText: Colors.white,
      );
    } catch (e) {
      _handleError('Failed to delete item', e);
    }
  }

  Future<bool> _showDeleteConfirmation() async {
    return await Get.dialog<bool>(
          AlertDialog(
            backgroundColor: AppColor.white,
            title: Text(
              'Delete Item',
              style: TextStyle(color: AppColor.colorPrimaryLight),
            ),
            content: const Text(
              'Are you sure you want to delete this item?',
              style: TextStyle(color: AppColor.colorPrimaryLight),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> loadGroceryItems() async {
    try {
      _setLoadingState(true);

      final itemsFromDb = await DataBaseHelper.instance.getGroceryItems(
        monthKey: selectedMonthKey.value,
      );

      groceryList.value = itemsFromDb;
      _setLoadingState(false);
    } catch (e) {
      _handleError('Failed to load grocery items', e);
    }
  }

  // Update your initMonthOptions method in grocery_logic.dart

  Future<void> initMonthOptions() async {
    try {
      final items = await DataBaseHelper.instance.getGroceryItems();

      if (items.isEmpty) {
        final now = DateTime.now();
        final currentMonthKey = DateFormat('yyyy-MM').format(now);
        selectedMonthKey.value = currentMonthKey;
        monthOptions.value = [currentMonthKey];
        return;
      }

      // Extract unique months and sort them chronologically (newest first)
      final uniqueMonths = items
          .map((e) => e.monthKey)
          .where((key) => key.isNotEmpty)
          .toSet()
          .toList();

      // Sort chronologically (newest first): 2025-10, 2025-09, 2025-08, etc.
      uniqueMonths.sort((a, b) => b.compareTo(a));

      // Update the list but preserve the current selection if it exists
      final previousSelection = selectedMonthKey.value;
      monthOptions.value = uniqueMonths;

      // Keep the same selection if it still exists, otherwise use the newest month
      if (uniqueMonths.contains(previousSelection)) {
        selectedMonthKey.value = previousSelection;
      } else {
        selectedMonthKey.value = uniqueMonths.first;
      }

      Debug.printLog(
        "📅 Month options updated: $uniqueMonths, selected: ${selectedMonthKey.value}",
      );
    } catch (e) {
      _handleError('Failed to initialize month options', e);
    }
  }

  // Also update onMonthChanged to not re-sort the list
  void onMonthChanged(String newMonthKey) {
    if (selectedMonthKey.value != newMonthKey) {
      selectedMonthKey.value = newMonthKey;
      loadGroceryItems(); // Only reload items, don't re-initialize months
      update();
    }
  }

  // Update your generateNextMonthGrocery method to be clearer

  Future<void> generateNextMonthGrocery() async {
    try {
      _setLoadingState(true);

      final currentMonthItems = await DataBaseHelper.instance.getGroceryItems(
        monthKey: selectedMonthKey.value,
      );

      if (currentMonthItems.isEmpty) {
        Get.dialog(
          AlertDialog(
            backgroundColor: AppColor.white,
            title: const Text(
              'No Items Found',
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              'No items found in the current month to generate predictions.\n\n'
              'Add some grocery items first, then try generating next month\'s list.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('OK')),
            ],
          ),
        );
        _setLoadingState(false);
        return;
      }

      // Calculate next month key
      final currentDate = DateFormat('yyyy-MM').parse(selectedMonthKey.value);
      final nextMonth = DateTime(currentDate.year, currentDate.month + 1, 1);
      final nextMonthKey = DateFormat('yyyy-MM').format(nextMonth);
      final nextMonthName = DateFormat('MMM yyyy').format(nextMonth);

      // Check if next month already has items
      final existingNextMonthItems = await DataBaseHelper.instance
          .getGroceryItems(monthKey: nextMonthKey);

      if (existingNextMonthItems.isNotEmpty) {
        final confirmed =
            await Get.dialog<bool>(
              AlertDialog(
                backgroundColor: AppColor.white,
                title: Text(
                  'Generate for $nextMonthName?',
                  style: TextStyle(color: AppColor.black),
                ),
                content: Text(
                  '$nextMonthName already has ${existingNextMonthItems.length} items.\n\n'
                  'Do you want to add more predictions based on your current month\'s purchases?',
                  style: TextStyle(color: AppColor.gray),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Get.back(result: false),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.back(result: true),
                    child: const Text(
                      'Add Predictions',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ) ??
            false;

        if (!confirmed) {
          _setLoadingState(false);
          return;
        }
      }

      // Only generate predictions from PURCHASED items
      final purchasedItems = currentMonthItems
          .where((item) => item.isPurchased == true)
          .toList();

      if (purchasedItems.isEmpty) {
        Get.dialog(
          AlertDialog(
            backgroundColor: AppColor.white,
            title: const Text(
              'No Purchased Items',
              style: TextStyle(color: AppColor.black),
            ),
            content: const Text(
              'No purchased items found to generate predictions.\n\n'
              'Mark some items as purchased (✓) first, then try generating next month\'s list.\n\n'
              'Only items you\'ve actually bought will be predicted for next month.',
              style: TextStyle(color: AppColor.gray),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('OK')),
            ],
          ),
        );
        _setLoadingState(false);
        return;
      }

      // Show confirmation with clear explanation
      final confirmed =
          await Get.dialog<bool>(
            AlertDialog(
              backgroundColor: AppColor.white,
              title: Text(
                'Generate $nextMonthName List?',
                style: TextStyle(color: AppColor.black),
              ),
              content: Text(
                'This will create predictions for $nextMonthName based on ${purchasedItems.length} items you purchased this month.\n\n'
                '• Items will be marked as "AI Predicted"\n'
                '• You can edit prices when you shop\n'
                '• Uncheck items you don\'t need next month',
                style: TextStyle(color: AppColor.gray),
              ),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Get.back(result: true),
                  child: const Text('Generate List'),
                ),
              ],
            ),
          ) ??
          false;

      if (!confirmed) {
        _setLoadingState(false);
        return;
      }

      // Generate predictions
      final predictedItems = <GroceryItemModel>[];

      for (final item in purchasedItems) {
        final predictedItem = GroceryItemModel(
          id: null,
          name: item.name,
          quantity: item.quantity,
          cost: '',
          // Will be predicted by AI when needed
          category: item.category,
          monthKey: nextMonthKey,
          isPurchased: false,
          isPredicted: true,
        );

        predictedItems.add(predictedItem);
      }

      // Save predicted items
      for (final item in predictedItems) {
        final insertedId = await DataBaseHelper.instance.insertGroceryItem(
          item,
        );
        item.id = insertedId;

        try {
          await FireStoreHelper().addOrUpdateGroceryItem(item);
        } catch (e) {
          debugPrint('Firestore sync failed for predicted item: $e');
        }
      }

      // Add next month to options if not already present
      if (!monthOptions.contains(nextMonthKey)) {
        // Insert in chronological order (newest first)
        final updatedOptions = [...monthOptions];
        updatedOptions.insert(0, nextMonthKey);
        monthOptions.value = updatedOptions;
      }

      // Switch to next month view
      selectedMonthKey.value = nextMonthKey;
      await loadGroceryItems();

      _setLoadingState(false);

      // Success message
      Get.snackbar(
        'Success!',
        'Generated ${predictedItems.length} items for $nextMonthName',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    } catch (e) {
      _handleError('Failed to generate next month grocery', e);
    }
  }

  Future<void> togglePurchased(int itemId, bool isPurchased) async {
    try {
      final itemIndex = groceryList.indexWhere((item) => item.id == itemId);
      if (itemIndex == -1) return;

      final item = groceryList[itemIndex];
      final updatedItem = GroceryItemModel(
        id: item.id,
        name: item.name,
        quantity: item.quantity,
        cost: item.cost,
        category: item.category,
        monthKey: item.monthKey,
        isPurchased: isPurchased,
        isPredicted: item.isPredicted,
      );

      await DataBaseHelper.instance.updateGroceryItem(updatedItem);

      try {
        await FireStoreHelper().addOrUpdateGroceryItem(updatedItem);
      } catch (e) {
        debugPrint('Firestore sync failed: $e');
      }

      groceryList[itemIndex] = updatedItem;
      groceryList.refresh();
    } catch (e) {
      _handleError('Failed to update purchase status', e);
    }
  }

  void _setLoadingState(bool loading) {
    isShowProgress.value = loading;
  }

  void _handleError(String message, dynamic error) {
    _setLoadingState(false);
    debugPrint('$message: $error');

    Get.snackbar(
      'Error',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.withOpacity(0.8),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void onClose() {
    nameController.dispose();
    quantityController.dispose();
    costController.dispose();
    categoryController.dispose();
    super.onClose();
  }

  // Fixed smart category field builder
  // Replace buildSmartCategoryField() with this cleaner version:
  Widget buildSmartCategoryField() {
    return GetBuilder<GroceryLogic>(
      id: 'category_field',
      builder: (controller) {
        final suggestedCategory =
        nameController.text.trim().isNotEmpty && isAiInitialized.value
            ? _aiService.getAutoSuggestedCategory(nameController.text.trim())
            : '';
        if (suggestedCategory.isNotEmpty) {
          categoryController.text = suggestedCategory;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppColor.colorPrimaryLight.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),

            // Show auto-detected category as a visual badge
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: suggestedCategory.isNotEmpty
                    ? Colors.green.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: suggestedCategory.isNotEmpty
                      ? Colors.green.withOpacity(0.3)
                      : Colors.grey.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    suggestedCategory.isNotEmpty
                        ? Icons.check_circle
                        : Icons.category,
                    color: suggestedCategory.isNotEmpty
                        ? Colors.green
                        : Colors.grey,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (suggestedCategory.isNotEmpty) ...[
                          Text(
                            suggestedCategory.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Auto-detected by AI',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.green.shade700,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ] else ...[
                          Text(
                            'Enter item name to detect category',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isAiInitialized.value)
                    const Icon(
                      Icons.auto_awesome,
                      color: Colors.green,
                      size: 18,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }


  // Fixed smart quantity field builder
  Widget buildSmartQuantityField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Quantity',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppColor.colorPrimaryLight.withOpacity(0.7),
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              '*',
              style: TextStyle(
                color: Colors.red,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GetBuilder<GroceryLogic>(
          builder: (controller) {
            final validOptions =
                nameController.text.trim().isNotEmpty && isAiInitialized.value
                ? _aiService.getValidQuantityOptions(nameController.text.trim())
                : quantityOptions;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
                color: Colors.grey.shade50,
              ),
              child: DropdownButtonFormField<String>(
                value: validOptions.contains(quantityController.text)
                    ? quantityController.text
                    : null,
                decoration: InputDecoration(
                  hintText: 'Select quantity',
                  prefixIcon: const Icon(
                    Icons.inventory_2,
                    color: AppColor.colorPrimaryLight,
                    size: 22,
                  ),
                  suffixIcon: validOptions != quantityOptions
                      ? const Icon(
                          Icons.auto_awesome,
                          color: Colors.green,
                          size: 18,
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
                items: validOptions.map((quantity) {
                  return DropdownMenuItem<String>(
                    value: quantity,
                    child: Text(
                      quantity,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    quantityController.text = value;
                  }
                },
                dropdownColor: Colors.white,
                icon: const Icon(
                  Icons.arrow_drop_down,
                  color: AppColor.colorPrimaryLight,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        TextField(
          controller: quantityController,
          style: TextStyle(
            fontSize: AppFontSize.size_14,
            fontWeight: FontWeight.w400,
            color: AppColor.colorPrimaryLight,
            fontFamily: Constant.fontFamilyNunitoSans,
          ),
          decoration: InputDecoration(
            hintText: 'Or enter custom quantity',
            hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: AppColor.colorPrimaryLight,
                width: 1,
              ),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            isDense: true,
          ),
        ),
      ],
    );
  }

  // Add missing import for accessing reactive variables
  void updateUI() {
    update(); // Force UI update
  }
}
