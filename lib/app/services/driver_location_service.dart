import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:get/get.dart';

import 'api_service.dart';
import 'auth_services.dart';

class DriverLocationService extends GetxService {
  final ApiService _apiService = Get.find<ApiService>();
  final AuthService _authService = Get.find<AuthService>();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final Rx<geo.Position?> currentUserPosition = Rx<geo.Position?>(null);
  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;

  StreamSubscription<geo.Position>? _positionStreamSubscription;
  bool _isBroadcastingLocation = false;

  @override
  void onInit() {
    super.onInit();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      if (!await geo.Geolocator.isLocationServiceEnabled()) {
        throw 'Les services de localisation sont désactivés.';
      }

      geo.LocationPermission permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
        if (permission == geo.LocationPermission.denied) {
          throw 'La permission de localisation a été refusée.';
        }
      }
      if (permission == geo.LocationPermission.deniedForever) {
        throw 'La permission est refusée de manière permanente.';
      }

      // Obtenir la première position
      currentUserPosition.value = await geo.Geolocator.getCurrentPosition();
      if (kDebugMode) {
        print("[LocationService] Première position obtenue: ${currentUserPosition.value}");
      }

      // Démarrer l'écoute continue
      _startLocationUpdates();

    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void startBroadcastingLocation() {
    if (kDebugMode) {
      print("[LocationService] Démarrage de la diffusion de la position vers Firestore.");
    }
    _isBroadcastingLocation = true;

    // Si on a déjà une position, on l'envoie immédiatement
    if (currentUserPosition.value != null) {
      _updateLocationInFirestore(currentUserPosition.value!);
    }
  }

  void stopBroadcastingLocation() {
    if (kDebugMode) {
      print("[LocationService] Arrêt de la diffusion de la position.");
    }
    _isBroadcastingLocation = false;
  }

  void _startLocationUpdates() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = geo.Geolocator.getPositionStream(
      locationSettings: const geo.LocationSettings(
        accuracy: geo.LocationAccuracy.high,
        distanceFilter: 10, // en mètres
      ),
    ).listen((position) {
      currentUserPosition.value = position;

      if (_isBroadcastingLocation) {
        _updateLocationInFirestore(position);
      }
    });
  }

  Future<void> _updateLocationInFirestore(geo.Position position) async {
    final driverId = _authService.currentDriver?.id;
    if (driverId == null) return; // Sécurité

    try {
      final geoPoint = GeoPoint(position.latitude, position.longitude);

      // 1. On demande le geohash à notre backend
      final geohash = await _apiService.getGeohashFromCoordinates(geoPoint);

      // 2. On prépare le payload complet de mise à jour
      final Map<String, dynamic> dataToUpdate = {
        'presence': {
          'status': 'ONLINE',
          'lastSeen': FieldValue.serverTimestamp(),
        },
        'dispatchStatus': 'AVAILABLE',
        'location': {
          'geohash': geohash,
          'geoPoint': geoPoint,
          'bearing': position.heading,
        },
        // On garde aussi l'ancien champ 'isOnline' pour la compatibilité avec votre UI actuelle
        'isOnline': true,
      };

      // 3. On met à jour le document du chauffeur
      await _db.collection('drivers').doc(driverId).update(dataToUpdate);
      if (kDebugMode) {
        print("[LocationService] Position mise à jour dans Firestore avec geohash.");
      }

    } catch (e) {
      if (kDebugMode) {
        print("[LocationService] Erreur lors de la mise à jour de la position dans Firestore: $e");
      }
      // On pourrait ajouter un petit Get.snackbar pour notifier le chauffeur d'un problème de réseau
    }
  }

  // Renommée pour plus de clarté
  void stopListeningToLocation() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    currentUserPosition.value = null; // Optionnel : réinitialiser la position
    if (kDebugMode) {
      print("[LocationService] Arrêt de l'écoute de la position GPS.");
    }
  }

  @override
  void onClose() {
    stopListeningToLocation();
    super.onClose();
  }
}