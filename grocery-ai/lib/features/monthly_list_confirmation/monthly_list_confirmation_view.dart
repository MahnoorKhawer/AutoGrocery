import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_appbar.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:intl/intl.dart';
import 'monthly_list_confirmation_logic.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_appbar.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/sizer_utils.dart';
import 'package:intl/intl.dart';
import 'monthly_list_confirmation_logic.dart';

class MonthlyListConfirmationView extends StatelessWidget {
  const MonthlyListConfirmationView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MonthlyListConfirmationLogic>(
      init: MonthlyListConfirmationLogic(),
      builder: (logic) {
        return Scaffold(
          appBar: CommonAppBar(
            title: 'Confirm Monthly List',
            onBackTap: () => Get.back(),
          ),
          body: Obx(() {
            if (logic.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }

            if (logic.items.isEmpty) {
              return const Center(child: Text('No list available'));
            }

            return Column(
              children: [
                // Header Card
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColor.colorPrimaryLight,
                        AppColor.colorPrimaryLight.withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        'Your ${DateFormat('MMMM yyyy').format(DateTime.parse('${logic.monthKey}-01'))} List is Ready!',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Review and uncheck any items you don\'t need',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // Summary
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                        'Selected Items',
                        '${logic.checkedItemsCount}',
                        Icons.shopping_cart,
                        Colors.blue,
                      ),
                      _buildSummaryItem(
                        'Estimated Cost',
                        'PKR ${logic.totalEstimatedCost.toStringAsFixed(0)}',
                        Icons.attach_money,
                        Colors.green,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Items List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: logic.items.length,
                    itemBuilder: (context, index) {
                      final item = logic.items[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: item.isChecked
                                ? AppColor.colorPrimaryLight.withOpacity(0.3)
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: CheckboxListTile(
                          value: item.isChecked,
                          onChanged: (value) => logic.toggleItem(item.id),
                          title: Text(
                            item.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: item.isChecked
                                  ? TextDecoration.none
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                          subtitle: Text(
                            '${item.quantity} • ${item.category} • PKR ${item.cost}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          activeColor: AppColor.colorPrimaryLight,
                        ),
                      );
                    },
                  ),
                ),

                // Confirm Button
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Obx(() => ElevatedButton(
                    onPressed: logic.isConfirming.value ? null : logic.confirmList,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.colorPrimaryLight,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: logic.isConfirming.value
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                      'Confirm List',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  )),
                ),
              ],
            );
          }),
        );
      },
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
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
}