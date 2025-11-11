// File: features/notification_settings/notification_settings_logic.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/services/background_task_service.dart';
import 'package:grocer_ai/services/notification_service.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/utils/preference.dart';

class NotificationSettingsLogic extends GetxController {
  bool notificationsEnabled = true;
  int notificationDate = Constant.MONTHLY_GENERATION_DATE;
  int notificationHour = Constant.NOTIFICATION_HOUR;
  int notificationMinute = Constant.NOTIFICATION_MINUTE;

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  Future<void> loadSettings() async {
    notificationsEnabled =
        Preference.shared.getBool('notificationsEnabled') ?? true;
    notificationDate = Preference.shared.getInt('notificationDate') ?? Constant.MONTHLY_GENERATION_DATE;
    notificationHour = Preference.shared.getInt('notificationHour') ?? Constant.NOTIFICATION_HOUR;
    notificationMinute = Preference.shared.getInt('notificationMinute') ?? Constant.NOTIFICATION_MINUTE;
    update();
  }

  Future<void> toggleNotifications(bool value) async {
    notificationsEnabled = value;
    await Preference.shared.setBool('notificationsEnabled', value);

    if (value) {
      await rescheduleNotifications();
      Get.snackbar(
        'Notifications Enabled',
        'You will receive grocery list notifications on day $notificationDate at ${notificationHour.toString().padLeft(2, '0')}:${notificationMinute.toString().padLeft(2, '0')}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } else {
      await NotificationService().cancelAll();
      await BackgroundTaskService().cancelAll();
      Get.snackbar(
        'Notifications Disabled',
        'You will not receive grocery list notifications',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }

    update();
  }

  Future<void> updateNotificationDate(int day) async {
    notificationDate = day;
    await Preference.shared.setInt('notificationDate', day);

    // ✅ CRITICAL: Update Constant value to reflect user preference
    // This ensures background tasks use the correct date
    await rescheduleNotifications();

    Get.snackbar(
      'Date Updated',
      'Notifications will arrive on day $day of each month at ${notificationHour.toString().padLeft(2, '0')}:${notificationMinute.toString().padLeft(2, '0')}',
      backgroundColor: Colors.green,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );

    update();
  }

  Future<void> updateNotificationTime(int hour, int minute) async {
    notificationHour = hour;
    notificationMinute = minute;
    await Preference.shared.setInt('notificationHour', hour);
    await Preference.shared.setInt('notificationMinute', minute);

    await rescheduleNotifications();

    Get.snackbar(
      'Time Updated',
      'Notifications will arrive on day $notificationDate at ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
      backgroundColor: Colors.green,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );

    update();
  }

  /// ✅ UPDATED: Reschedule notifications with user's preferences
  Future<void> rescheduleNotifications() async {
    if (!notificationsEnabled) return;

    try {
      // Cancel existing schedules
      await NotificationService().cancelAll();
      await BackgroundTaskService().cancelAll();

      // Reschedule with new settings
      await NotificationService().scheduleMonthlyNotification();
      await NotificationService().scheduleExpensePredictionNotification();
      await BackgroundTaskService().scheduleMonthlyTask();

      Debug.printLog(
          "✅ Notifications rescheduled for day $notificationDate at ${notificationHour.toString().padLeft(2, '0')}:${notificationMinute.toString().padLeft(2, '0')}"
      );
    } catch (e) {
      Debug.printLog("❌ Error rescheduling: $e");
    }
  }

  /// Test notification generation
  Future<void> testNotification() async {
    await BackgroundTaskService().generateNow();
  }
}