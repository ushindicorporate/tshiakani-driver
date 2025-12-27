import 'dart:async';
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../services/api_service.dart';
import '../../services/driver_location_service.dart';
import '../../services/map_wrapper_service.dart';
import '../../services/ride_service.dart';

class RideRequestController extends GetxController {
  final RideService _rideService = Get.find<RideService>();
  final MapWrapperService _mapWrapperService = Get.find();
  final ApiService _apiService = Get.find();
  final DriverLocationService _locationService = Get.find();

  Timer? _countdownTimer;
  static const int countdownDuration = 100000; // 20 secondes pour accepter
  final RxInt countdown = countdownDuration.obs;
  final durationToPickup = 0.obs;

  @override
  void onInit() {
    super.onInit();

    startCountdown();
    calculateRouteToPickup();
  }

  /// Calcule l'itinéraire et met à jour la durée et la carte.
  Future<void> calculateRouteToPickup() async {
    final driverPosition = _locationService.currentUserPosition.value;
    final ride = _rideService.pendingRides.value.first;
    if (driverPosition == null) return;

    final driverPos = Position(driverPosition.longitude, driverPosition.latitude);

    final pickupPos = Position(
      ride.pickupLocation.geoPoint.longitude,
      ride.pickupLocation.geoPoint.latitude,
    );

    // UN SEUL APPEL À VOTRE BACKEND
    final routeDetails = await _apiService.getRouteDetails(driverPos, pickupPos);

    if (routeDetails != null) {
      // On met à jour la durée affichée dans l'UI
      durationToPickup.value = routeDetails.durationInMinutes;

      // On demande au MapService de dessiner la route sur la carte
      // _mapService.drawRouteFromPolyline(routeDetails.encodedPolyline);
    } else {
      // Gérer le cas où aucune route n'est trouvée
      durationToPickup.value = 0;
      Get.snackbar("Erreur d'itinéraire", "Impossible de calculer l'itinéraire vers le passager.");
    }
  }

  /// Démarre le compte à rebours.
  void startCountdown() {
    countdown.value = countdownDuration;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (countdown.value > 0) {
        countdown.value--;
      } else {
        // Le temps est écoulé, on rejette automatiquement la course
        timer.cancel();
        rejectAndClose();
      }
    });
  }

  /// Action pour accepter la course et fermer l'écran.
  Future<void> acceptAndClose() async {
    final selectedRide = _rideService.selectedRide.value;

    if(selectedRide == null) return;

    _countdownTimer?.cancel();
    try {
      await _rideService.acceptCurrentOffer();
      Get.back(); // Ferme l'écran de requête
      // TODO: Naviguer vers l'écran de course active
      // Get.toNamed(Routes.ACTIVE_RIDE, arguments: ride);
    } catch (e) {
      Get.snackbar("Erreur", "Impossible d'accepter la course.");
      Get.back(); // Ferme même en cas d'erreur
    }
  }

  /// Action pour rejeter la course et fermer l'écran.
  Future<void> rejectAndClose() async {
    _countdownTimer?.cancel();
    try {
      final selectedRide = _rideService.selectedRide.value;

      if(selectedRide != null){
        // await _rideService.rejectRide(selectedRide);
      }
    } finally {
      // On ferme l'écran dans tous les cas.
      _mapWrapperService.closeRideRequest();
    }
  }

  // CRUCIAL : Annuler le timer quand le contrôleur est détruit.
  @override
  void onClose() {
    _countdownTimer?.cancel();
    super.onClose();
  }
}