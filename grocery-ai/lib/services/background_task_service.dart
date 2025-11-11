// lib/services/background_task_service.dart

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/database/helper/database_helper.dart';
import 'package:grocer_ai/database/helper/firestore_helper.dart';
import 'package:grocer_ai/database/tables/app_notification_model.dart';
import 'package:grocer_ai/services/notification_service.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:intl/intl.dart';
import 'package:workmanager/workmanager.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      Debug.printLog("🔄 Background task triggered: $task");

      switch (task) {
        case Constant.MONTHLY_LIST_TASK:
          await _generateMonthlyListInBackground();
          break;
        default:
          Debug.printLog("⚠️ Unknown task: $task");
      }

      return Future.value(true);
    } catch (e) {
      Debug.printLog("❌ Background task failed: $e");
      return Future.value(false);
    }
  });
}

/// Generate monthly list in background
Future<void> _generateMonthlyListInBackground() async {
  try {
    final now = DateTime.now();
    final currentMonthKey = DateFormat('yyyy-MM').format(now);

    // ✅ CHECK: Verify generation status AND pending list existence
    final alreadyGenerated = await DataBaseHelper.instance
        .isListAlreadyGenerated(currentMonthKey);

    // Get pending list to check if it actually exists
    final pendingListData = await DataBaseHelper.instance
        .getPendingMonthlyList(currentMonthKey);

    final pendingListExists = pendingListData != null;

    // ✅ Only block if BOTH conditions are true
    if (alreadyGenerated && pendingListExists) {
      Debug.printLog(
        "⚠️ List already generated and pending for $currentMonthKey, skipping...",
      );
      Get.snackbar(
        'Already Generated',
        'Your monthly list for ${DateFormat.MMMM().format(now)} is already prepared',
        backgroundColor: AppColor.colorPrimaryLight,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    // ✅ If list was generated but doesn't exist (confirmed/discarded), allow regeneration
    if (alreadyGenerated && !pendingListExists) {
      Debug.printLog(
        "🔄 List was previously generated but confirmed/deleted. Allowing regeneration for $currentMonthKey",
      );
    }

    // Calculate previous month
    final previousMonth = DateTime(now.year, now.month - 1);
    final previousMonthKey = DateFormat('yyyy-MM').format(previousMonth);

    Debug.printLog("📅 Generating list for: $currentMonthKey from previous month: $previousMonthKey");

    // ✅ Get last month's items using YOUR existing method
    final previousMonthItems = await DataBaseHelper.instance.getGroceryItems(
      monthKey: previousMonthKey,
    );

    // Filter only purchased items
    final purchasedItems = previousMonthItems
        .where((item) => item.isPurchased == true)
        .toList();

    if (purchasedItems.isEmpty) {
      Debug.printLog("⚠️ No purchased items found for prediction");
      Get.snackbar(
        'No Data Available',
        'No purchased items from ${DateFormat.MMMM().format(previousMonth)} to generate predictions',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    // ✅ Insert pending list metadata using YOUR existing method
    await DataBaseHelper.instance.insertPendingMonthlyList(
      currentMonthKey,
      now,
    );

    // ✅ Prepare items for insertion
    final pendingItems = <Map<String, dynamic>>[];
    for (final item in purchasedItems) {
      pendingItems.add({
        'monthKey': currentMonthKey,
        'name': item.name,
        'quantity': item.quantity,
        'cost': item.cost,
        'category': item.category,
        'isChecked': 1,
      });
    }

    // ✅ Insert pending items using YOUR existing method
    await DataBaseHelper.instance.insertPendingMonthlyItems(pendingItems);

    // ✅ SAVE GENERATION STATUS using YOUR existing method
    await DataBaseHelper.instance.saveListGenerationStatus(
      ListGenerationStatus(
        monthKey: currentMonthKey,
        isGenerated: true,
        isConfirmed: false,
        generatedAt: now,
      ),
    );

    // ✅ Sync to Firebase using YOUR existing method (optional)
    //Todo:Sync to firebase...Just un-comment
    // try {
    //   await FireStoreHelper().addOrUpdatePendingList(
    //     currentMonthKey,
    //     now,
    //     pendingItems,
    //   );
    // } catch (e) {
    //   Debug.printLog("❌ Failed to sync pending list to Firebase: $e");
    // }

    // Calculate target month for notification message
    int targetMonth = now.month + 1;
    int targetYear = now.year;
    if (targetMonth > 12) {
      targetMonth = 1;
      targetYear++;
    }
    final targetDateObj = DateTime(targetYear, targetMonth, 1);

    // ✅ Create in-app notification using YOUR existing method
    await DataBaseHelper.instance.insertNotification(
      AppNotificationModel(
        title: 'Monthly Grocery List Ready! 🛒',
        message:
        'Your grocery list for ${DateFormat.MMMM().format(targetDateObj)} has been generated. Tap to review.',
        type: 'monthly_list',
        monthKey: currentMonthKey,
        isRead: false,
        createdAt: now,
      ),
    );

    // ✅ Show system notification
    await NotificationService().showImmediateNotification(currentMonthKey);

    // ✅ Check for expense prediction using YOUR existing methods
    final hasEnoughData = await DataBaseHelper.instance.hasMinimumSpendingData();

    if (hasEnoughData) {
      final predictedExpense = await DataBaseHelper.instance.predictMonthlyExpense();

      await DataBaseHelper.instance.insertNotification(
        AppNotificationModel(
          title: 'Monthly Expense Prediction 💰',
          message:
          'Based on your spending habits, your estimated expense for ${DateFormat.MMMM().format(targetDateObj)} is PKR ${predictedExpense.toStringAsFixed(0)}',
          type: 'expense_prediction',
          monthKey: currentMonthKey,
          isRead: false,
          createdAt: now,
        ),
      );

      await NotificationService().showExpensePredictionNotification(
        currentMonthKey,
        predictedExpense,
      );
    }

    Get.snackbar(
      'List Generated! 🛒',
      'Your monthly list for ${DateFormat.MMMM().format(targetDateObj)} is ready',
      backgroundColor: Colors.green,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );

    Debug.printLog("✅ Generated list and notification for $currentMonthKey via background task");

  } catch (e) {
    Debug.printLog("❌ Error in background generation: $e");
    Get.snackbar(
      'Generation Failed',
      'Failed to generate monthly list. Please try again.',
      backgroundColor: Colors.red,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }
}

/// Background Task Service Manager
class BackgroundTaskService {
  static final BackgroundTaskService _instance =
  BackgroundTaskService._internal();

  factory BackgroundTaskService() => _instance;

  BackgroundTaskService._internal();

  /// Initialize workmanager
  Future<void> initialize() async {
    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: true, // Set to false in production
      );

      Debug.printLog("✅ Background Task Service initialized");
    } catch (e) {
      Debug.printLog("❌ Error initializing background tasks: $e");
      rethrow;
    }
  }

  /// Schedule monthly recurring task
  Future<void> scheduleMonthlyTask() async {
    try {
      // Cancel any existing tasks first
      await Workmanager().cancelAll();

      final now = DateTime.now();

      // ✅ FIXED: Use ONLY constants from YOUR Constant class
      // No user preferences for now - just use defaults
      final notificationDate = Constant.MONTHLY_GENERATION_DATE;
      final notificationHour = Constant.NOTIFICATION_HOUR;
      final notificationMinute = Constant.NOTIFICATION_MINUTE;

      Debug.printLog(
          "📅 Using notification settings: Day $notificationDate at "
              "${notificationHour.toString().padLeft(2, '0')}:"
              "${notificationMinute.toString().padLeft(2, '0')}"
      );

      // Calculate next execution time
      DateTime targetDate = DateTime(
        now.year,
        now.month,
        notificationDate,
        notificationHour,
        notificationMinute,
      );

      // If target date has passed this month, schedule for next month
      if (targetDate.isBefore(now)) {
        int nextYear = now.year;
        int nextMonth = now.month + 1;

        if (nextMonth > 12) {
          nextYear++;
          nextMonth = 1;
        }

        // Handle months with fewer days (e.g., Feb 30 doesn't exist)
        int targetDay = notificationDate;
        int daysInMonth = DateTime(nextYear, nextMonth + 1, 0).day;
        if (targetDay > daysInMonth) {
          targetDay = daysInMonth;
          Debug.printLog("⚠️ Adjusted day from $notificationDate to $targetDay for month $nextMonth");
        }

        targetDate = DateTime(
          nextYear,
          nextMonth,
          targetDay,
          notificationHour,
          notificationMinute,
        );
      }

      final delay = targetDate.difference(now);

      Debug.printLog("📅 Scheduling monthly task for: $targetDate");
      Debug.printLog("⏱️ Initial delay: ${delay.inHours} hours (${delay.inMinutes} minutes)");

      // Register periodic task (runs every 30 days)
      await Workmanager().registerPeriodicTask(
        Constant.MONTHLY_LIST_TASK,
        Constant.MONTHLY_LIST_TASK,
        frequency: const Duration(days: 30),
        initialDelay: delay,
        constraints: Constraints(
          networkType: NetworkType.notRequired,
          requiresBatteryNotLow: false,
          requiresCharging: false,
          requiresDeviceIdle: false,
          requiresStorageNotLow: false,
        ),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );

      Debug.printLog("✅ Monthly task scheduled successfully");
    } catch (e, stackTrace) {
      Debug.printLog("❌ Error scheduling monthly task: $e");
      Debug.printLog("❌ Stack trace: $stackTrace");
      rethrow;
    }
  }

  /// Generate list immediately (for testing)
  Future<void> generateNow() async {
    try {
      Debug.printLog("🧪 Triggering immediate list generation (test mode)");
      await _generateMonthlyListInBackground();
      Debug.printLog("✅ Immediate generation completed");
    } catch (e) {
      Debug.printLog("❌ Error in immediate generation: $e");
      rethrow;
    }
  }

  /// Cancel all scheduled tasks
  Future<void> cancelAll() async {
    await Workmanager().cancelAll();
    Debug.printLog("✅ All background tasks cancelled");
  }

  /// Cancel specific task
  Future<void> cancelTask(String taskName) async {
    await Workmanager().cancelByUniqueName(taskName);
    Debug.printLog("✅ Task $taskName cancelled");
  }
}