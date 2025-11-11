import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:grocer_ai/database/helper/database_helper.dart';
import 'package:grocer_ai/database/tables/app_notification_model.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/features/dashboard/home/home_controller.dart';

class NotificationsLogic extends GetxController {
  List<AppNotificationModel> notifications = [];
  bool isLoading = false;
  bool hasUnreadNotifications = false;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    try {
      isLoading = true;
      update(['notificationsList']);

      notifications = await DataBaseHelper.instance.getAllNotifications();
      hasUnreadNotifications = notifications.any((n) => !n.isRead);

      isLoading = false;
      update(['notificationsList']);

      Debug.printLog("✅ Loaded ${notifications.length} notifications");
    } catch (e) {
      isLoading = false;
      update(['notificationsList']);
      Debug.printLog("❌ Error loading notifications: $e");
    }
  }

  Future<void> markAsRead(int notificationId) async {
    try {
      await DataBaseHelper.instance.markNotificationAsRead(notificationId);
      await loadNotifications();

      // Update home screen badge
      _updateHomeScreenBadge();

      Get.snackbar(
        'Success',
        'Notification marked as read',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Debug.printLog("❌ Error marking notification as read: $e");
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await DataBaseHelper.instance.markAllNotificationsAsRead();
      await loadNotifications();

      // Update home screen badge
      _updateHomeScreenBadge();

      Get.snackbar(
        'Success',
        'All notifications marked as read',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Debug.printLog("❌ Error marking all notifications as read: $e");
    }
  }

  Future<void> deleteNotification(int notificationId) async {
    try {
      await DataBaseHelper.instance.deleteNotification(notificationId);
      await loadNotifications();

      // Update home screen badge
      _updateHomeScreenBadge();

      Get.snackbar(
        'Success',
        'Notification deleted',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Debug.printLog("❌ Error deleting notification: $e");
    }
  }

  void handleNotificationTap(AppNotificationModel notification) async {
    // Mark as read if unread
    if (!notification.isRead) {
      await markAsRead(notification.id!);
    }

    // Navigate based on notification type
    if (notification.type == 'monthly_list') {
      Get.back(); // Close notifications screen
      Get.toNamed(
        AppRoutes.monthlyListConfirmation,
        parameters: {'monthKey': notification.monthKey},
      );
    } else // ✅ NEW: Handle AI expense prediction notifications
    if (notification.type == 'expense_prediction') {
      Get.back(); // Close notifications screen

      // Refresh home screen to show updated AI prediction
      if (Get.isRegistered<HomeController>()) {
        final homeController = Get.find<HomeController>();
        await homeController.loadExpensePrediction();
        await homeController.refreshHomeScreen();
        Debug.printLog(
          "✅ Refreshed home screen after AI expense notification tap",
        );
      }
    }
  }

  void _updateHomeScreenBadge() {
    try {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().loadUnreadNotificationCount();
      }
    } catch (e) {
      Debug.printLog("⚠️ Could not update home screen badge: $e");
    }
  }
}
