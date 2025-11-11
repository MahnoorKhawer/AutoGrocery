import 'package:grocer_ai/Widgets/common_appbar.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:grocer_ai/generated/assets.dart';

import '../../../Widgets/common_text.dart' show CommonText;
import '../../../database/tables/wishlist_model.dart';
import '../main/dashboard_logic.dart';
import 'summary_logic.dart';

import 'package:grocer_ai/Widgets/common_appbar.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/utils/color.dart';

import '../../../Widgets/common_text.dart' show CommonText;
import '../../../database/tables/wishlist_model.dart';
import 'summary_logic.dart';

class SummaryView extends StatelessWidget {
  const SummaryView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SummaryLogic>(
      builder: (logic) {
        return Scaffold(
          appBar: CommonAppBar(
            title: 'Monthly Summary',
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: IconButton(
                  icon: Icon(
                    Icons.refresh,
                    color: AppColor.white,
                  ),
                  onPressed: logic.refreshData,
                ),
              ),
            ],
          ),
          body: logic.isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
            onRefresh: () async => logic.refreshData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Month Selector Card
                  _buildMonthSelectorCard(logic),

                  const SizedBox(height: 24),

                  // Financial Overview - Clean Cards
                  _buildFinancialOverview(logic),

                  const SizedBox(height: 24),

                  // Budget Status Indicator
                  _buildBudgetStatusCard(logic),

                  const SizedBox(height: 24),

                  // Wishlist Analysis
                  _buildWishlistAnalysis(logic),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMonthSelectorCard(SummaryLogic logic) {
    return Container(
      padding: const EdgeInsets.all(20),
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month,
                color: AppColor.colorPrimaryLight,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Select Month',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() => Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.shade50,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: logic.selectedMonthKey,
                isExpanded: true,
                icon: Icon(
                  Icons.arrow_drop_down,
                  color: AppColor.colorPrimaryLight,
                ),
                dropdownColor: Colors.white,
                onChanged: logic.onMonthChanged,
                style: TextStyle(
                  color: AppColor.colorPrimaryLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                items: logic.monthOptions.map((month) {
                  return DropdownMenuItem<String>(
                    value: month,
                    child: Text(logic.getMonthDisplayName(month)),
                  );
                }).toList(),
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildFinancialOverview(SummaryLogic logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Financial Overview',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),

        // Income and Spending Row
        Row(
          children: [
            Expanded(
              child: _buildFinancialCard(
                title: 'Income',
                amount: logic.getFormattedCurrency(logic.monthlyIncome),
                icon: Icons.account_balance_wallet,
                color: Colors.blue,
                subtitle: 'Monthly',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFinancialCard(
                title: 'Spending',
                amount: logic.getFormattedCurrency(logic.monthlyGrocerySpending),
                icon: Icons.shopping_cart,
                color: Colors.orange,
                subtitle: 'Groceries',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Savings - Full Width
        _buildFinancialCard(
          title: 'Savings',
          amount: logic.getFormattedCurrency(logic.monthlySavings),
          icon: Icons.savings,
          color: logic.getSavingsColor(),
          subtitle: logic.getSavingsText(),
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildFinancialCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
    required String subtitle,
    bool isFullWidth = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            amount,
            style: TextStyle(
              fontSize: isFullWidth ? 24 : 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w400,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetStatusCard(SummaryLogic logic) {
    final utilization = logic.budgetUtilization;
    final status = logic.budgetStatus;

    Color statusColor;
    IconData statusIcon;

    if (utilization <= 50) {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
    } else if (utilization <= 75) {
      statusColor = Colors.blue;
      statusIcon = Icons.info;
    } else if (utilization <= 90) {
      statusColor = Colors.orange;
      statusIcon = Icons.warning;
    } else {
      statusColor = Colors.red;
      statusIcon = Icons.error;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Budget Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress Bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Budget Utilization',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  Text(
                    '${utilization.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (utilization / 100).clamp(0.0, 1.0),
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistAnalysis(SummaryLogic logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Wishlist Analysis',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            if (logic.totalWishlistItems > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColor.colorPrimaryLight.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${logic.totalWishlistItems} items',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColor.colorPrimaryLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        if (logic.isWishlistLoading)
          const Center(child: CircularProgressIndicator())
        else if (logic.wishlistItems.isEmpty)
          _buildEmptyWishlistCard()
        else ...[
            // Summary Card
            _buildWishlistSummaryCard(logic),

            const SizedBox(height: 16),

            // Affordable Items
            if (logic.affordableItems.isNotEmpty) ...[
              _buildAffordableSection(logic),
              const SizedBox(height: 16),
            ],

            // Unaffordable Items
            if (logic.unaffordableItems.isNotEmpty)
              _buildUnaffordableSection(logic),
          ],
      ],
    );
  }

  Widget _buildEmptyWishlistCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.star_outline, size: 32, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            'No wishlist items yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add items to see affordability analysis',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistSummaryCard(SummaryLogic logic) {
    return Container(
      padding: const EdgeInsets.all(20),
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
      ),
      child: Column(
        children: [
          Text(
            logic.getWishlistSummary(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildWishlistStat(
                  'Affordable',
                  logic.affordableItems.length.toString(),
                  Colors.green,
                  Icons.check_circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildWishlistStat(
                  'Need Saving',
                  logic.unaffordableItems.length.toString(),
                  Colors.orange,
                  Icons.savings,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildWishlistStat(
                  'Completed',
                  logic.fulfilledWishlistItems.toString(),
                  Colors.blue,
                  Icons.done_all,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistStat(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAffordableSection(SummaryLogic logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 16),
              const SizedBox(width: 6),
              Text(
                'You can afford these items!',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.green.shade700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...logic.affordableItems.map((item) => _buildWishlistItemCard(
          item: item,
          isAffordable: true,
          onMarkFulfilled: () => logic.markWishlistItemAsFulfilled(item),
        )).toList(),
      ],
    );
  }

  Widget _buildUnaffordableSection(SummaryLogic logic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.savings, color: Colors.orange, size: 16),
              const SizedBox(width: 6),
              Text(
                'Save more for these items',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...logic.unaffordableItems.map((item) => _buildWishlistItemCard(
          item: item,
          isAffordable: false,
          savings: logic.monthlySavings,
        )).toList(),
      ],
    );
  }

  Widget _buildWishlistItemCard({
    required WishlistModel item,
    required bool isAffordable,
    VoidCallback? onMarkFulfilled,
    double? savings,
  }) {
    final itemCost = double.tryParse(item.cost) ?? 0.0;
    final shortageAmount = savings != null ? itemCost - savings : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAffordable ? Colors.green.withOpacity(0.3) : Colors.orange.withOpacity(0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isAffordable ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isAffordable ? Icons.check_circle : Icons.access_time,
              color: isAffordable ? Colors.green : Colors.orange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'PKR ${item.cost}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (!isAffordable && shortageAmount > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Need PKR ${shortageAmount.toStringAsFixed(0)} more',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isAffordable && onMarkFulfilled != null)
            ElevatedButton(

              onPressed: (){
                Get.find<DashboardLogic>().changeTab(
                  2,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Buy Now',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

