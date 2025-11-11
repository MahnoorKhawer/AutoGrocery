import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/Widgets/common_appbar.dart';
import 'package:grocer_ai/Widgets/common_button.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:intl/intl.dart';
import '../../Widgets/common_button_one.dart';
import '../../database/helper/database_helper.dart';
import '../../database/tables/app_notification_model.dart';
import '../../utils/debug.dart';
import 'notification_settings_logic.dart';

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.light, // if your app bar is dark
        statusBarBrightness: Brightness.light, // for iOS
      ),
    );
    return Scaffold(
      backgroundColor: Get.theme.colorScheme.background,
      appBar: CommonAppBar(title: 'Notification Settings', onBackTap: Get.back),
      body: GetBuilder<NotificationSettingsLogic>(
        builder: (logic) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Enable/Disable Notifications
              Card(
                color: AppColor.white,
                child: SwitchListTile(
                  title: const Text('Enable Notifications'),
                  subtitle: const Text(
                    'Turn on/off all grocery list notifications',
                  ),
                  value: logic.notificationsEnabled,
                  onChanged: (value) => logic.toggleNotifications(value),
                  activeColor: AppColor.colorPrimaryLight,
                ),
              ),

              const SizedBox(height: 16),

              // Notification Date
              Card(
                color: AppColor.white,
                child: ListTile(
                  leading: const Icon(
                    Icons.calendar_today,
                    color: AppColor.colorPrimaryLight,
                  ),
                  title: const Text('Notification Date'),
                  subtitle: Text(
                    'Day ${logic.notificationDate} of every month',
                  ),
                  trailing: TextButton(
                    onPressed: logic.notificationsEnabled
                        ? () => _showDatePicker(context, logic)
                        : null,
                    child: const Text('Change'),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Notification Time
              Card(
                color: AppColor.white,
                child: ListTile(
                  leading: const Icon(
                    Icons.access_time,
                    color: AppColor.colorPrimaryLight,
                  ),
                  title: const Text('Notification Time'),
                  subtitle: Text(
                    '${logic.notificationHour.toString().padLeft(2, '0')}:${logic.notificationMinute.toString().padLeft(2, '0')}',
                  ),
                  trailing: TextButton(
                    onPressed: logic.notificationsEnabled
                        ? () => _showTimePicker(context, logic)
                        : null,
                    child: const Text('Change'),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Test Notification Button
              if (logic.notificationsEnabled)
                ElevatedButton.icon(
                  onPressed: () => logic.testNotification(),
                  icon: const Icon(Icons.notification_add),
                  label: const Text('Test Notification'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.colorPrimaryLight,
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              const SizedBox(height: 24),
              // Button for testing expense prediction
              CommonButton(
                text: 'Test Expense Prediction (3+ Months)',
                onTap: () async {
                  try {
                    final hasEnoughData = await DataBaseHelper.instance.hasMinimumSpendingData();

                    if (!hasEnoughData) {
                      Get.snackbar(
                        'Insufficient Data',
                        'You need at least 3 months of spending history for predictions',
                        backgroundColor: Colors.orange,
                        colorText: Colors.white,
                        duration: const Duration(seconds: 3),
                      );
                      return;
                    }

                    final predictedExpense = await DataBaseHelper.instance.predictMonthlyExpense();
                    final currentMonthKey = DateFormat('yyyy-MM').format(DateTime.now());

                    // Create expense prediction notification
                    await DataBaseHelper.instance.insertNotification(
                      AppNotificationModel(
                        title: 'Monthly Expense Prediction (Test)',
                        message:
                        'Based on your spending habits, your estimated expense for ${DateFormat.MMMM().format(DateTime.now())} is PKR ${predictedExpense.toStringAsFixed(0)}',
                        type: 'expense_prediction',
                        monthKey: currentMonthKey,
                        isRead: false,
                        createdAt: DateTime.now(),
                      ),
                    );

                    Get.snackbar(
                      'Prediction Generated',
                      'Estimated expense: PKR ${predictedExpense.toStringAsFixed(0)}',
                      backgroundColor: Colors.green,
                      colorText: Colors.white,
                      duration: const Duration(seconds: 3),
                    );

                    Debug.printLog("💰 Test expense prediction: PKR ${predictedExpense.toStringAsFixed(0)}");
                  } catch (e) {
                    Debug.printLog("❌ Error generating expense prediction: $e");
                    Get.snackbar(
                      'Error',
                      'Failed to generate prediction',
                      backgroundColor: Colors.red,
                      colorText: Colors.white,
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDatePicker(BuildContext context, NotificationSettingsLogic logic) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColor.white,
        title: const Text('Select Day of Month'),
        content: SizedBox(
          width: 300,
          height: 300,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: 31,
            itemBuilder: (context, index) {
              final day = index + 1;
              final isSelected = day == logic.notificationDate;

              return GestureDetector(
                onTap: () {
                  logic.updateNotificationDate(day);
                  Get.back();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColor.colorPrimaryLight
                        : Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '$day',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showTimePicker(
    BuildContext context,
    NotificationSettingsLogic logic,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: logic.notificationHour,
        minute: logic.notificationMinute,
      ),

      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColor.colorPrimaryLight,
              onPrimary: Colors.white, // text on primary buttons
              onSurface: Colors.black, // text color
              surface: Colors.white, // dialog background
            ),
            dialogBackgroundColor: Colors.white, // ensures white dialog
            timePickerTheme: const TimePickerThemeData(
              backgroundColor: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      logic.updateNotificationTime(picked.hour, picked.minute);
    }
  }
}
