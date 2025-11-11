import 'package:get/get.dart';
import 'monthly_list_confirmation_logic.dart';

class MonthlyListConfirmationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => MonthlyListConfirmationLogic());
  }
}