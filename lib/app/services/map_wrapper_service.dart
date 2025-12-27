import 'package:get/get.dart';

enum MapPage { home, rideRequest }

class MapWrapperService extends GetxService {
  final currentPage = MapPage.home.obs;

  void goToHome() => currentPage.value = MapPage.home;
  void gotToRideRequest() => currentPage.value = MapPage.rideRequest;

  void closeRideRequest() {
    currentPage.value = MapPage.home;
  }
}