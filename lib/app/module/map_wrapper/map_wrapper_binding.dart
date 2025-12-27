import 'package:get/get.dart';

import '../home/home_controller.dart';
import '../ride_request/ride_request_controller.dart';

class MapWrapperBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(() => HomeController(), fenix: true);
    Get.lazyPut<RideRequestController>(() => RideRequestController(), fenix: true);
  }
}