import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox_maps;

import '../../models/driver_model.dart';
import '../../models/ride_model.dart';
import '../../services/auth_services.dart';
import '../../services/driver_location_service.dart';
import '../../services/driver_map_service.dart';
import '../../services/location_permission_service.dart';
import '../../services/map_wrapper_service.dart';
import '../../services/ride_service.dart';


class HomeController extends GetxController {
  // --- DÉPENDANCES ---
  final AuthService _authService = Get.find();
  final DriverLocationService _locationService = Get.find();
  final DriverMapService _mapService = Get.find();
  final LocationPermissionService _permissionService = Get.find();
  final RideService _rideService = Get.find();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MapWrapperService _mapWrapperService = Get.find();

  // --- ÉTAT DE L'UI ---
  final RxBool isLoading = false.obs;
  final selectedTabIndex = 0.obs;

  // Un drapeau pour s'assurer qu'on ne lance pas 2 écrans de requête en même temps.
  var isCurrentlyViewingRequest = false;

  // variable pour suivre la position du panel (0.0 = fermé, 1.0 = ouvert)
  final panelPosition = 0.0.obs;

  // --- DRIVER DATA ---
  final Rxn<Driver> driver = Rxn<Driver>();

  // --- DONNÉES DE COURSE ---
  final RxList<RideModel> pendingRides = <RideModel>[].obs;
  late final StreamSubscription<List<RideModel>> _pendingRidesSubscription;

  // --- ABONNEMENTS AUX SERVICES ---
  StreamSubscription? _driverStatusSubscription;
  StreamSubscription? _locationSubscription;

  // --- PROPRIÉTÉS DE LA CARTE (LOCALES À CETTE PAGE) ---
  mapbox_maps.MapboxMap? mapboxMap;

  // --- STATISTIQUES ---
  final RxString dailyEarnings = "0 CDF".obs;
  final RxString timeOnline = "0h 0m".obs;
  final RxInt ridesCompleted = 0.obs;
  // Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    _initialize();
    _initializePickupLocation();

    _pendingRidesSubscription = _rideService.pendingRides.listen(_handleNewRides);
  }

  void _initialize() async {
    driver.value = _authService.currentDriver;
    ever(_authService.driver, _onDriverChanged);
  }

  /// Gère l'arrivée de nouvelles courses en attente.
  void _handleNewRides(List<RideModel> availableRides) async {
    final isOnline = _authService.currentDriver?.isOnline ?? false;

    // Conditions pour déclencher la redirection :
    // 1. Le conducteur doit être en ligne.
    // 2. Il ne doit pas déjà être en train de voir une autre requête.
    // 3. Il doit y avoir au moins une course disponible.
    if (isOnline && !isCurrentlyViewingRequest && availableRides.isNotEmpty) {

      // VERROUILLAGE : On empêche le lancement d'autres écrans.
      isCurrentlyViewingRequest = true;

      // On prend la première course de la liste.
      final rideToShow = availableRides.first;

      if (kDebugMode) {
        print("Nouvelle course détectée (${rideToShow.id}). Lancement de l'écran de requête...");
      }

      _mapWrapperService.gotToRideRequest();
    }
  }

  void _initializePickupLocation() {
    // Écouter une seule fois la première position valide du LocationService
    once(_locationService.currentUserPosition, (position) async {
      if (position != null) {
        final mapPoint = mapbox_maps.Point(coordinates: mapbox_maps.Position(position.longitude, position.latitude));
        _mapService.flyTo(mapPoint, zoom: 16.0);
        _redrawRideMarkersAndCenter(position);
      }
    }, condition: () => _locationService.currentUserPosition.value != null);
  }

  void _redrawRideMarkersAndCenter(geo.Position position) {
    final markers = <mapbox_maps.PointAnnotationOptions>[];

    markers.add(
        mapbox_maps.PointAnnotationOptions(
          geometry: mapbox_maps.Point(coordinates: mapbox_maps.Position(
            position.longitude, position.latitude,
          )),
          image: _mapService.driverIcon,
          iconSize: 0.1,
          iconAnchor: mapbox_maps.IconAnchor.BOTTOM,
        )
    );

    _mapService.drawRideMarkers(markers);
  }

  /// Méthode de rappel pour quand le conducteur se connecte/déconnecte
  void _onDriverChanged(Driver? newDriver) {
    driver.value = newDriver;
    if (newDriver == null) {
      // Si le conducteur se déconnecte, on arrête tout
      _locationService.stopListeningToLocation();
    }
  }

  @override
  void onClose() {
    _driverStatusSubscription?.cancel();
    _locationSubscription?.cancel();
    _pendingRidesSubscription.cancel();
    super.onClose();
  }

  /// Appelée par le bouton "Go Online" / "Go Offline"
  Future<void> toggleOnlineStatus() async {
    if (isLoading.value) return; // Empêche les double-clics
    final driverId = _authService.currentDriver?.id;
    if (driverId == null) return;

    isLoading.value = true;

    final bool isCurrentlyOnline = _authService.currentDriver?.isOnline ?? false;

    try {
      if (!isCurrentlyOnline) {
        final hasPermission = await _permissionService.checkAndRequestPermissions();
        if (!hasPermission) {
          Get.snackbar("Permission Refusée", "Impossible de passer en ligne sans la permission de localisation.");
          return;
        }
        _locationService.startBroadcastingLocation();
      } else {
        _locationService.stopBroadcastingLocation();
        await _firestore.collection('drivers').doc(driverId).update({
          'isOnline': false,
          'presence.status': 'OFFLINE',
        });
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de changer votre statut: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// changer l'onglet
  void changeTabIndex(int index) {
    selectedTabIndex.value = index;
  }

  /// mettre à jour la position
  void updatePanelPosition(double position) {
    panelPosition.value = position;
  }

  /// Méthode pour recentrer la carte sur la position du conducteur.
  /// Peut être appelée par un bouton dans l'UI.
  void centerOnDriver() {
    // 1. On récupère la position actuelle depuis le service de localisation.
    final currentPosition = _locationService.currentUserPosition.value;
    if (currentPosition != null) {
      // 2. On crée un Point Mapbox.
      final point = mapbox_maps.Point(
        coordinates: mapbox_maps.Position(
          currentPosition.longitude,
          currentPosition.latitude,
        ),
      );
      // 3. On utilise la méthode du service pour piloter la carte.
      _mapService.flyTo(point, zoom: 16.0);
    }
  }

  // Gère la déconnexion
  Future<void> logout() async {
    await _firestore.collection('drivers').doc(_authService.currentDriver!.id).update({'isOnline': false});
    _authService.logout();
  }
}