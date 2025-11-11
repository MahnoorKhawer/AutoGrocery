import 'package:get/get.dart';
import '../grocery/grocery_binding.dart';
import '../home/home_binding.dart';
import '../settings/settings_binding.dart';
import '../summary/summary_binding.dart';
import '../wishlist/wishlist_binding.dart';
import 'dashboard_logic.dart';


class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => DashboardLogic());
    HomeBinding().dependencies();
    GroceryBinding().dependencies();
    WishlistBinding().dependencies();
    SummaryBinding().dependencies();
    SettingsBinding().dependencies();
  }
}
