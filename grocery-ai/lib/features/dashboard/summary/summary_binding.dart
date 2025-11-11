import 'package:get/get.dart';

import 'summary_logic.dart';


class SummaryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => SummaryLogic());
  }
}
