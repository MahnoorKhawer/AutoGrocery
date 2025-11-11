import 'package:grocer_ai/Widgets/common_appbar.dart';

import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:intl/intl.dart';

import 'grocery_logic.dart';
import '../../../database/tables/grocery_item_table.dart';
import '../../../utils/constant.dart';

class GroceryView extends StatelessWidget {
  const GroceryView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GroceryLogic>(
      init: GroceryLogic(),
      builder: (logic) {
        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: CommonAppBar(
            title: 'Grocery List',
            actions: [
              // IconButton(
              //   icon: Icon(Icons.auto_awesome, color: AppColor.white),
              //   onPressed: logic.generateNextMonthGrocery,
              //   tooltip: 'Generate Next Month',
              // ),
              // ✅ NEW: Refresh button
              Padding(
                padding: const EdgeInsets.only(right: 4.0),
                child: IconButton(
                  icon: const Icon(Icons.refresh, color: AppColor.white),
                  onPressed: () async {
                    logic.isShowProgress.value = true;
                    await logic.initMonthOptions();
                    await logic.loadGroceryItems();
                    logic.isShowProgress.value = false;

                    Get.snackbar(
                      'Refreshed',
                      'Grocery list updated',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.green.withOpacity(0.8),
                      colorText: Colors.white,
                      duration: const Duration(seconds: 2),
                    );
                  },
                  tooltip: 'Refresh List',
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: IconButton(
                  icon: const Icon(Icons.search, color: AppColor.white),
                  onPressed: () => _showSearchDialog(context, logic),
                ),
              ),
            ],
          ),

          body: SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            child: Column(
              children: [
                _buildMonthSelector(logic),
                _buildTopSummaryCard(logic),

                Obx(
                  () => logic.isShowProgress.value
                      ? const Center(child: CircularProgressIndicator())
                      : _buildGroceryList(logic),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => logic.openGroceryDialog(),
            backgroundColor: AppColor.colorPrimaryLight,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  // Update your _buildTopSummaryCard in grocery_view.dart
  // Add this info dialog to explain the summary card
  // Add this to your grocery_view.dart

  Widget _buildTopSummaryCard(GroceryLogic logic) {
    return Obx(() {
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColor.colorPrimaryLight.withOpacity(0.9),
              AppColor.colorPrimaryLight.withOpacity(0.5),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header with info button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  logic.getMonthDisplayName(logic.selectedMonthKey.value),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => _showSummaryExplanation(logic),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Items Summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  'Total Items',
                  '${logic.totalItems}',
                  Icons.shopping_cart,
                  Colors.white,
                ),
                _buildSummaryItem(
                  'Purchased',
                  '${logic.purchasedItems}',
                  Icons.check_circle,
                  AppColor.colorSecondaryLight,
                ),
                _buildSummaryItem(
                  'Pending',
                  '${logic.remainingItems}',
                  Icons.pending_actions,
                  Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white30),
            const SizedBox(height: 12),

            // Financial Summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCostItem(
                  'Est. Total',
                  logic.totalEstimatedCost,
                  Colors.white,
                ),
                _buildCostItem('Spent', logic.actualSpentCost, Colors.white),
                _buildCostItem(
                  'Remaining',
                  logic.remainingBudgetCost,
                  AppColor.white,
                ),
              ],
            ),

            if (logic.predictedItems > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColor.colorPrimaryLight.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${logic.predictedItems} AI Predicted Items',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  // Add this method to show explanation dialog
  void _showSummaryExplanation(GroceryLogic logic) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColor.white,
        title: Row(
          children: [
            Icon(Icons.info_outline, color: AppColor.colorPrimaryLight),
            const SizedBox(width: 8),
            const Text('Summary Explanation'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildExplanationItem(
                'Est. Total',
                'PKR ${logic.totalEstimatedCost.toStringAsFixed(0)}',
                'Total estimated cost of all items in your grocery list (AI predictions + actual prices)',
              ),
              const SizedBox(height: 12),
              _buildExplanationItem(
                'Spent',
                'PKR ${logic.actualSpentCost.toStringAsFixed(0)}',
                'Money actually spent on purchased items (items with checkmarks)',
              ),
              const SizedBox(height: 12),
              _buildExplanationItem(
                'Remaining',
                'PKR ${logic.remainingBudgetCost.toStringAsFixed(0)}',
                'Estimated cost of items you haven\'t purchased yet',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: AppColor.colorPrimaryLight,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'How it works:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColor.colorPrimaryLight,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '• Check items when you purchase them\n'
                      '• This moves them from "Remaining" to "Spent"\n'
                      '• Use this to track your grocery budget',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColor.colorPrimaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Got it!')),
        ],
      ),
    );
  }

  // Helper for explanation items
  Widget _buildExplanationItem(
    String label,
    String amount,
    String description,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColor.colorPrimaryLight,
              ),
            ),
            Text(amount, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildSummaryItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildCostItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(
          'Rs. ${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: color.withOpacity(0.8), fontSize: 12),
        ),
      ],
    );
  }
  Widget _buildMonthSelector(GroceryLogic logic) {
    return Obx(() {
      // Sort monthOptions by actual date value
      final sortedMonths = logic.monthOptions.toList()
        ..sort((a, b) {
          final dateA = DateFormat('yyyy-MM').parse(a);
          final dateB = DateFormat('yyyy-MM').parse(b);
          return dateA.compareTo(dateB);
        });

      return Container(
        height: 60,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: sortedMonths.length,
          itemBuilder: (context, index) {
            final monthKey = sortedMonths[index];
            final isSelected = logic.selectedMonthKey.value == monthKey;
            final date = DateFormat('yyyy-MM').parse(monthKey);
            final displayText = DateFormat('MMM yyyy').format(date);

            return GestureDetector(
              onTap: () => logic.onMonthChanged(monthKey),
              child: Container(
                margin: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColor.colorPrimaryLight
                      : AppColor.colorPrimaryLight.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  displayText,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildGroceryList(GroceryLogic logic) {
    return Obx(() {
      if (logic.groceryList.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_basket_outlined,
                size: 40,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'No groceries found',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap + to add your first item',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
              ),
            ],
          ),
        );
      }

      return ListView.builder(
        shrinkWrap: true,
        physics:NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: logic.groceryList.length,
        itemBuilder: (context, index) {
          final item = logic.groceryList[index];
          return _buildGroceryItem(logic, item, index);
        },
      );
    });
  }

  Widget _buildGroceryItem(
    GroceryLogic logic,
    GroceryItemModel item,
    int index,
  ) {
    final isPurchased = item.isPurchased == true;
    final isPredicted = item.isPredicted == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: isPurchased
            ? Border.all(
                color: AppColor.colorPrimaryLight.withOpacity(0.3),
                width: 2,
              )
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Checkbox
            GestureDetector(
              onTap: () => logic.togglePurchased(item.id!, !isPurchased),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isPurchased
                      ? AppColor.colorPrimaryLight
                      : Colors.transparent,
                  border: Border.all(
                    color: isPurchased
                        ? AppColor.colorPrimaryLight
                        : Colors.grey.shade400,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: isPurchased
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ),
            const SizedBox(width: 16),

            // Item details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isPurchased
                                ? Colors.grey.shade600
                                : Colors.black87,
                            decoration: isPurchased
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      if (isPredicted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.colorSecondaryLight.withOpacity(
                              0.1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColor.colorSecondaryLight.withOpacity(
                                0.3,
                              ),
                            ),
                          ),
                          child: const Text(
                            'PREDICTED',
                            style: TextStyle(
                              color: AppColor.colorPrimaryLight,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 14,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Qty: ${item.quantity}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.category_outlined,
                        size: 14,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.category.isEmpty ? 'General' : item.category,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (item.cost.isNotEmpty && item.cost != '0') ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Rs. ',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColor.colorPrimaryLight,
                          ),
                        ),
                        Text(
                          item.cost,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColor.colorPrimaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Action buttons
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColor.colorPrimaryLight,
                  onPressed: () => logic.openGroceryDialog(item: item),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  color: Colors.red,
                  onPressed: () => logic.deleteItem(item.id!),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSearchDialog(BuildContext context, GroceryLogic logic) {
    showDialog(
      context: context,
      builder: (context) => SearchDialog(logic: logic),
    );
  }
}

class SearchDialog extends StatefulWidget {
  final GroceryLogic logic;

  const SearchDialog({Key? key, required this.logic}) : super(key: key);

  @override
  State<SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<SearchDialog> {
  final TextEditingController searchController = TextEditingController();
  List<GroceryItemModel> searchResults = [];

  @override
  void initState() {
    super.initState();
    searchResults = widget.logic.groceryList;
  }

  void _performSearch(String query) {
    setState(() {
      searchResults = widget.logic.searchItems(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.8,
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColor.colorPrimaryLight,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  const Text(
                    'Search Groceries',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Search input
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: searchController,
                onChanged: _performSearch,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search by name or category...',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            _performSearch('');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColor.colorPrimaryLight),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
            ),

            // Results count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    '${searchResults.length} item${searchResults.length != 1 ? 's' : ''} found',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Search results
            Expanded(
              child: searchResults.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: searchResults.length,
                      itemBuilder: (context, index) {
                        final item = searchResults[index];
                        return _buildSearchResultItem(item);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            searchController.text.isEmpty
                ? 'Start typing to search'
                : 'No items found',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (searchController.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Try searching with different keywords',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResultItem(GroceryItemModel item) {
    final isPurchased = item.isPurchased == true;
    final isPredicted = item.isPredicted == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isPurchased
            ? AppColor.colorPrimaryLight.withOpacity(0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPurchased
              ? AppColor.colorPrimaryLight.withOpacity(0.2)
              : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: isPurchased
                ? AppColor.colorPrimaryLight
                : Colors.transparent,
            border: Border.all(
              color: isPurchased
                  ? AppColor.colorPrimaryLight
                  : Colors.grey.shade400,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: isPurchased
              ? const Icon(Icons.check, color: Colors.white, size: 14)
              : null,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.name,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 16,

                  fontWeight: FontWeight.w600,
                  color: isPurchased ? Colors.grey.shade600 : Colors.black87,
                  decoration: isPurchased ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            // if (isPredicted)
            //   Container(
            //     padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            //     decoration: BoxDecoration(
            //       color: AppColor.colorSecondaryLight.withOpacity(0.1),
            //       borderRadius: BorderRadius.circular(8),
            //       border: Border.all(color: AppColor.colorSecondaryLight.withOpacity(0.3)),
            //     ),
            //     child: const Text(
            //       'PREDICTED',
            //       style: TextStyle(
            //         color: AppColor.colorPrimaryLight,
            //         fontSize: 4,
            //         fontWeight: FontWeight.bold,
            //       ),
            //     ),
            //   ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isPredicted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColor.colorSecondaryLight.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColor.colorSecondaryLight.withOpacity(0.3),
                  ),
                ),
                child: const Text(
                  'PREDICTED',
                  style: TextStyle(
                    color: AppColor.colorPrimaryLight,
                    fontSize: 6,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            // const SizedBox(height: 4),
            // Column(
            //   children: [
            //     Icon(
            //       Icons.inventory_2_outlined,
            //       size: 12,
            //       color: Colors.grey.shade500,
            //     ),
            //     const SizedBox(width: 4),
            //     Text(
            //       'Qty: ${item.quantity}',
            //       style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            //     ),
            //     const SizedBox(width: 12),
            //     Icon(
            //       Icons.category_outlined,
            //       size: 12,
            //       color: Colors.grey.shade500,
            //     ),
            //     const SizedBox(width: 4),
            //     Text(
            //       item.category.isEmpty ? 'General' : item.category,
            //       style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            //     ),
            //   ],
            // ),
            if (item.cost.isNotEmpty && item.cost != '0') ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    Icons.attach_money,
                    size: 12,
                    color: AppColor.colorSecondaryLight,
                  ),
                  Text(
                    item.cost,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColor.colorPrimaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 18),
              color: AppColor.colorPrimaryLight,
              onPressed: () {
                Navigator.of(context).pop();
                widget.logic.openGroceryDialog(item: item);
              },
            ),
            IconButton(
              icon: Icon(
                isPurchased ? Icons.undo : Icons.check_circle_outline,
                size: 18,
              ),
              color: isPurchased
                  ? AppColor.colorPrimaryLight
                  : AppColor.colorSecondaryLight,
              onPressed: () =>
                  widget.logic.togglePurchased(item.id!, !isPurchased),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

//
class GroceryBottomSheetDialog extends StatefulWidget {
  final bool isEdit;
  final VoidCallback onSave;

  const GroceryBottomSheetDialog({
    Key? key,
    required this.isEdit,
    required this.onSave,
  }) : super(key: key);

  @override
  State<GroceryBottomSheetDialog> createState() =>
      _GroceryBottomSheetDialogState();
}

class _GroceryBottomSheetDialogState extends State<GroceryBottomSheetDialog> {
  @override
  Widget build(BuildContext context) {
    final logic = Get.find<GroceryLogic>();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Title with AI indicator
                Row(
                  children: [
                    Icon(
                      widget.isEdit ? Icons.edit : Icons.add_shopping_cart,
                      color: AppColor.colorPrimaryLight,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.isEdit
                            ? 'Edit Grocery Item'
                            : 'Add Grocery Item',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    // AI Status Indicator
                    Obx(
                      () => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: logic.isAiInitialized.value
                              ? Colors.green.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: logic.isAiInitialized.value
                                ? Colors.green.withOpacity(0.3)
                                : Colors.orange.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.psychology,
                              size: 14,
                              color: logic.isAiInitialized.value
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              logic.isAiInitialized.value
                                  ? 'AI Ready'
                                  : 'AI Loading',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: logic.isAiInitialized.value
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Item Name Field with Autocomplete
                _buildInputFieldWithSuggestions(
                  controller: logic.nameController,
                  label: 'Item Name',
                  hint: 'e.g., Milk, Bread, Apples',
                  icon: Icons.shopping_basket,
                  isRequired: true,
                  logic: logic,
                ),
                const SizedBox(height: 16),

                // Category Dropdown
                logic.buildSmartCategoryField(),
                const SizedBox(height: 16),

                // Quantity Dropdown
                // Replace your current quantity field with:
                logic.buildSmartQuantityField(),
                // _buildQuantityDropdown(logic),
                const SizedBox(height: 16),

                // Cost Field with AI Prediction (only show in edit mode)
                if (widget.isEdit) ...[
                  _buildCostFieldWithAI(logic),
                  const SizedBox(height: 32),
                ] else ...[
                  // Show AI prediction info for new items
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.blue,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Price will be predicted automatically using AI based on item details',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: Colors.grey.shade400),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Obx(
                        () => ElevatedButton(
                          onPressed: logic.isShowProgress.value
                              ? null
                              : widget.onSave,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.colorPrimaryLight,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: logic.isShowProgress.value
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  widget.isEdit ? 'Update Item' : 'Add Item',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }


  // Cost field with AI prediction (only for edit mode)
  Widget _buildCostFieldWithAI(GroceryLogic logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Cost (PKR)',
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
            const Spacer(),
            // AI Predict Button
            Obx(
              () => logic.isAiInitialized.value
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.colorPrimaryLight.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: InkWell(
                        onTap: logic.predictItemPrice,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            logic.isPredictingPrice.value
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColor.colorPrimaryLight,
                                    ),
                                  )
                                : const Icon(
                                    Icons.psychology,
                                    size: 14,
                                    color: AppColor.colorPrimaryLight,
                                  ),
                            const SizedBox(width: 4),
                            Text(
                              logic.isPredictingPrice.value
                                  ? 'Predicting...'
                                  : 'AI Predict',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColor.colorPrimaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: logic.costController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          cursorColor: AppColor.colorPrimaryLight,
          style: TextStyle(
            fontSize: AppFontSize.size_14,
            fontWeight: FontWeight.w400,
            color: AppColor.colorPrimaryLight,
            fontFamily: Constant.fontFamilyNunitoSans,
          ),
          decoration: InputDecoration(
            hintText: 'Enter actual cost',
            hintStyle: TextStyle(
              fontSize: AppFontSize.size_15,
              fontWeight: FontWeight.w400,
              color: AppColor.gray,
              fontFamily: Constant.fontFamilyNunitoSans,
            ),
            prefixIcon: const Icon(
              Icons.attach_money,
              color: AppColor.colorPrimaryLight,
              size: 22,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.colorPrimaryLight,
                width: 2,
              ),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }

  // Input field with autocomplete suggestions
  Widget _buildInputFieldWithSuggestions({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required GroceryLogic logic,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppColor.colorPrimaryLight.withOpacity(0.7),
              ),
            ),
            if (isRequired) ...[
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
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          cursorColor: AppColor.colorPrimaryLight,
          style: TextStyle(
            fontSize: AppFontSize.size_14,
            fontWeight: FontWeight.w400,
            color: AppColor.colorPrimaryLight,
            fontFamily: Constant.fontFamilyNunitoSans,
          ),
          onChanged: (value) {
            logic.onItemNameChanged(value);
            setState(() {}); // Refresh to show suggestions
          },
          // onChanged: (value) {
          //   // Trigger auto-prediction when item name changes
          //   if (label == 'Item Name') {
          //     logic.onItemNameChanged(value);
          //   }
          //   setState(() {}); // Refresh to show/hide suggestions
          // },
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: AppFontSize.size_15,
              fontWeight: FontWeight.w400,
              color: AppColor.gray,
              fontFamily: Constant.fontFamilyNunitoSans,
            ),
            prefixIcon: Icon(icon, color: AppColor.colorPrimaryLight, size: 22),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.colorPrimaryLight,
                width: 2,
              ),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
        // Show suggestions for item name
        if (label == 'Item Name' && controller.text.length > 1)
          Obx(() {
            if (!logic.isAiInitialized.value) return const SizedBox();

            final suggestions = logic.getItemSuggestions(controller.text);
            if (suggestions.isEmpty) return const SizedBox();

            return Container(
              margin: const EdgeInsets.only(top: 4),
              constraints: const BoxConstraints(maxHeight: 150),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: suggestions.take(3).length,
                itemBuilder: (context, index) {
                  final suggestion = suggestions[index];
                  return ListTile(
                    dense: true,
                    title: Text(
                      suggestion,
                      style: const TextStyle(fontSize: 14),
                    ),
                    leading: const Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: AppColor.colorPrimaryLight,
                    ),
                    onTap: () {
                      controller.text = suggestion;
                      logic.onItemNameChanged(suggestion);
                      setState(() {}); // Hide suggestions
                    },
                  );
                },
              ),
            );
          }),
      ],
    );
  }



}
