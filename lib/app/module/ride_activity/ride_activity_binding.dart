import 'package:get/get.dart';

import 'ride_activity_controller.dart';

class RideActivityBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => RideActivityController());
  }
}