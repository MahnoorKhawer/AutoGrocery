import 'package:get/get.dart';

import 'notification_settings_logic.dart';

class NotificationSettingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => NotificationSettingsLogic());
  }
}