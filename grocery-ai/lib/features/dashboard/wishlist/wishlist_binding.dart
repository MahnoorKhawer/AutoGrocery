import 'package:get/get.dart';
import 'wishlist_logic.dart';

class WishlistBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => WishlistLogic());
  }
}
