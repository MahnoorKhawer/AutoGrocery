import 'package:get/get.dart';

import 'grocery_logic.dart';


class GroceryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => GroceryLogic());
  }
}
