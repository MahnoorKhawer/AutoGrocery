import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'dart:io' show Platform;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() => _instance;

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Initialize notification service with proper timezone configuration
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Configure local time zone
      await _configureLocalTimeZone();

      // Android initialization settings
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization settings
      const DarwinInitializationSettings initializationSettingsDarwin =
          DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          );

      final InitializationSettings initializationSettings =
          InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsDarwin,
          );

      // Initialize with notification response callback
      await flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
        onDidReceiveBackgroundNotificationResponse: _notificationTapBackground,
      );

      _isInitialized = true;
      Debug.printLog("✅ Notification Service initialized successfully");
    } catch (e) {
      Debug.printLog("❌ Error initializing notification service: $e");
      rethrow;
    }
  }

  /// Configure timezone based on device location
  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      Debug.printLog("🌍 Timezone set to: $timeZoneName");
    } catch (e) {
      Debug.printLog("⚠️ Could not get timezone, using default: $e");
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
    }
  }

  /// Handle notification tap (foreground)
  /// Handle notification tap (foreground)
  void _onNotificationTapped(NotificationResponse response) {
    final String? payload = response.payload;
    Debug.printLog("📱 Notification tapped - Payload: $payload");

    if (payload != null) {
      if (payload.startsWith('monthly_list_')) {
        // Extract month key from payload
        final monthKey = payload.replaceFirst('monthly_list_', '');
        Debug.printLog("📅 Navigating to confirmation screen for: $monthKey");

        // Navigate to monthly list confirmation screen
        Get.toNamed(
          AppRoutes.monthlyListConfirmation,
          parameters: {'monthKey': monthKey},
        );
      } else if (payload == 'expense_prediction') {
        // ✅ Handle expense prediction notification tap
        Debug.printLog("💰 Navigating to notifications for expense prediction");

        // Navigate to notification page where expense predictions are shown
        Get.toNamed(AppRoutes.notifications);
      }
    }
  }

  // void _onNotificationTapped(NotificationResponse response) {
  //   final String? payload = response.payload;
  //   Debug.printLog("📱 Notification tapped - Payload: $payload");
  //
  //   if (payload != null && payload.startsWith('monthly_list_')) {
  //     // Extract month key from payload
  //     final monthKey = payload.replaceFirst('monthly_list_', '');
  //     Debug.printLog("📅 Navigating to confirmation screen for: $monthKey");
  //
  //     // Navigate to monthly list confirmation screen
  //     Get.toNamed(
  //       AppRoutes.monthlyListConfirmation,
  //       parameters: {'monthKey': monthKey},
  //     );
  //   }
  // }

  /// Handle notification tap (background) - must be top-level or static
  @pragma('vm:entry-point')
  static void _notificationTapBackground(NotificationResponse response) {
    Debug.printLog(
      "📱 Background notification tapped - Payload: ${response.payload}",
    );
    // Background taps are handled when app opens via _onNotificationTapped
  }

  /// Request notification permissions (Android 13+ and iOS)
  Future<bool> requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
            flutterLocalNotificationsPlugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >();

        // Android 13+ requires explicit permission
        final bool? granted = await androidImplementation
            ?.requestNotificationsPermission();

        Debug.printLog(
          "✅ Android notification permission: ${granted ?? false}",
        );
        return granted ?? false;
      } else if (Platform.isIOS) {
        final IOSFlutterLocalNotificationsPlugin? iosImplementation =
            flutterLocalNotificationsPlugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >();

        final bool? result = await iosImplementation?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

        Debug.printLog("✅ iOS notification permission: ${result ?? false}");
        return result ?? false;
      }

      return true;
    } catch (e) {
      Debug.printLog("❌ Error requesting permissions: $e");
      return false;
    }
  }

  /// Check if notifications are enabled (Android)
  Future<bool> areNotificationsEnabled() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      final bool? enabled = await androidImplementation
          ?.areNotificationsEnabled();
      return enabled ?? false;
    }
    return true; // iOS doesn't have this check
  }

  /// Schedule monthly recurring notification
  Future<void> scheduleMonthlyNotification() async {
    try {
      // Cancel any existing monthly notifications first
      await flutterLocalNotificationsPlugin.cancel(
        Constant.MONTHLY_LIST_NOTIFICATION_ID,
      );

      final now = DateTime.now();

      // Calculate next notification time
      DateTime scheduledDate = DateTime(
        now.year,
        now.month,
        Constant.MONTHLY_GENERATION_DATE,
        Constant.NOTIFICATION_HOUR,
        Constant.NOTIFICATION_MINUTE,
      );

      // If the date has passed this month, schedule for next month
      if (scheduledDate.isBefore(now)) {
        int nextYear = now.year;
        int nextMonth = now.month + 1;

        // ✅ Properly handle year transitions
        if (nextMonth > 12) {
          nextYear++;
          nextMonth = 1;
        }

        // ✅ CRITICAL: Validate day exists in target month
        int targetDay = Constant.MONTHLY_GENERATION_DATE;
        int daysInMonth = DateTime(nextYear, nextMonth + 1, 0).day;

        if (targetDay > daysInMonth) {
          targetDay =
              daysInMonth; // Use last day of month if target day doesn't exist
          Debug.printLog(
            "⚠️ Adjusted day from ${Constant.MONTHLY_GENERATION_DATE} to $targetDay for month $nextMonth",
          );
        }

        scheduledDate = DateTime(
          nextYear,
          nextMonth,
          targetDay,
          Constant.NOTIFICATION_HOUR,
          Constant.NOTIFICATION_MINUTE,
        );
      }

      final tz.TZDateTime scheduledTz = tz.TZDateTime.from(
        scheduledDate,
        tz.local,
      );

      // Android notification details with proper channel configuration
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'monthly_list_channel',
            'Monthly Grocery Lists',
            channelDescription:
                'Notifications for monthly grocery list generation',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            enableVibration: true,
            playSound: true,
          );

      // iOS notification details
      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Schedule the notification with monthly repeat
      await flutterLocalNotificationsPlugin.zonedSchedule(
        Constant.MONTHLY_LIST_NOTIFICATION_ID,
        'Your Monthly Grocery List is Ready! 🛒',
        'Tap to review and confirm your AI-generated grocery list',
        scheduledTz,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
        payload: 'monthly_list_${scheduledDate.toString().substring(0, 7)}',
      );

      Debug.printLog("✅ Monthly notification scheduled for: $scheduledDate");
      Debug.printLog(
        "📅 Will repeat monthly on day ${Constant.MONTHLY_GENERATION_DATE}",
      );
    } catch (e) {
      Debug.printLog("❌ Error scheduling monthly notification: $e");
      rethrow;
    }
  }

  /// Show immediate notification (for testing or manual triggers)
  Future<void> showImmediateNotification(String monthKey) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'monthly_list_channel',
            'Monthly Grocery Lists',
            channelDescription:
                'Notifications for monthly grocery list generation',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            enableVibration: true,
            playSound: true,
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await flutterLocalNotificationsPlugin.show(
        Constant.MONTHLY_LIST_NOTIFICATION_ID,
        'Your Monthly Grocery List is Ready! 🛒',
        'Tap to review and confirm your AI-generated list',
        notificationDetails,
        payload: 'monthly_list_$monthKey',
      );

      Debug.printLog("✅ Immediate notification shown for: $monthKey");
    } catch (e) {
      Debug.printLog("❌ Error showing immediate notification: $e");
    }
  }

  /// Check pending notifications (for debugging)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  /// Cancel all notifications
  Future<void> cancelAll() async {
    await flutterLocalNotificationsPlugin.cancelAll();
    Debug.printLog("✅ All notifications cancelled");
  }

  /// Cancel specific notification
  Future<void> cancel(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
    Debug.printLog("✅ Notification $id cancelled");
  }

  /// Get active notifications (Android 6.0+ / iOS 10.0+)
  Future<List<ActiveNotification>?> getActiveNotifications() async {
    try {
      return await flutterLocalNotificationsPlugin.getActiveNotifications();
    } catch (e) {
      Debug.printLog("⚠️ Could not get active notifications: $e");
      return null;
    }
  }

  ///Expanse Prediction Notification Service
  /// Schedule monthly recurring notification for expense predictions
  Future<void> scheduleExpensePredictionNotification() async {
    try {
      // Cancel any existing expense prediction notifications first
      await flutterLocalNotificationsPlugin.cancel(
        Constant.EXPENSE_PREDICTION_NOTIFICATION_ID,
      );

      final now = DateTime.now();

      // Calculate next notification time using constants
      DateTime scheduledDate = DateTime(
        now.year,
        now.month,
        Constant.EXPENSE_PREDICTION_DATE,
        Constant.EXPENSE_PREDICTION_HOUR,
        Constant.EXPENSE_PREDICTION_MINUTE,
      );

      // If the date has passed this month, schedule for next month
      if (scheduledDate.isBefore(now)) {
        int nextYear = now.year;
        int nextMonth = now.month + 1;

        // ✅ Properly handle year transitions
        if (nextMonth > 12) {
          nextYear++;
          nextMonth = 1;
        }

        // ✅ CRITICAL: Validate day exists in target month
        int targetDay = Constant.EXPENSE_PREDICTION_DATE;
        int daysInMonth = DateTime(nextYear, nextMonth + 1, 0).day;

        if (targetDay > daysInMonth) {
          targetDay = daysInMonth;
          Debug.printLog(
            "⚠️ Adjusted day from ${Constant.EXPENSE_PREDICTION_DATE} to $targetDay for month $nextMonth",
          );
        }

        scheduledDate = DateTime(
          nextYear,
          nextMonth,
          targetDay,
          Constant.EXPENSE_PREDICTION_HOUR,
          Constant.EXPENSE_PREDICTION_MINUTE,
        );
      }

      final tz.TZDateTime scheduledTz = tz.TZDateTime.from(
        scheduledDate,
        tz.local,
      );

      // Android notification details with proper channel configuration
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'expense_prediction_channel',
            'Expense Predictions',
            channelDescription:
                'AI-powered expense predictions based on spending history',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            enableVibration: true,
            playSound: true,
          );

      // iOS notification details
      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Schedule the notification with monthly repeat
      await flutterLocalNotificationsPlugin.zonedSchedule(
        Constant.EXPENSE_PREDICTION_NOTIFICATION_ID,
        'Your Spending Forecast is Ready! 📊',
        'Check your AI-predicted expenses for next month based on 3 months of data',
        scheduledTz,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
        payload: 'expense_prediction',
      );

      Debug.printLog(
        "✅ Expense prediction notification scheduled for: $scheduledDate",
      );
      Debug.printLog(
        "📅 Will repeat monthly on day ${Constant.EXPENSE_PREDICTION_DATE}",
      );
    } catch (e) {
      Debug.printLog("❌ Error scheduling expense prediction notification: $e");
      rethrow;
    }
  }

  /// Show immediate expense prediction notification (when prediction is generated)
  Future<void> showExpensePredictionNotification(
    String monthKey,
    double predictedExpense,
  ) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'expense_prediction_channel',
            'Expense Predictions',
            channelDescription:
                'AI-powered expense predictions based on spending history',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            enableVibration: true,
            playSound: true,
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await flutterLocalNotificationsPlugin.show(
        Constant.EXPENSE_PREDICTION_NOTIFICATION_ID + 1,
        // Different ID to avoid conflict
        'Your Spending Forecast is Ready! 📊',
        'Estimated expense: PKR ${predictedExpense.toStringAsFixed(0)} - Tap to view details',
        notificationDetails,
        payload: 'expense_prediction',
      );

      Debug.printLog(
        "✅ Expense prediction notification shown: PKR ${predictedExpense.toStringAsFixed(0)}",
      );
    } catch (e) {
      Debug.printLog("❌ Error showing expense prediction notification: $e");
    }
  }
}
