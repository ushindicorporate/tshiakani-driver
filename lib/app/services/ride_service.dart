// lib/app/data/services/ride_service.dart

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../models/ride_model.dart';

class RideService extends GetxService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
  final CollectionReference _ridesCollection = FirebaseFirestore.instance.collection('rides');
  final Rx<List<RideModel>> pendingRides = Rx<List<RideModel>>([]);
  final Rx<RideModel?> selectedRide = Rx<RideModel?>(null);

  // --- ÉTATS OBSERVABLES ---
  final Rxn<RideModel> currentRideOffer = Rxn<RideModel>();
  final RxBool isProcessingOffer = false.obs;
  StreamSubscription? _offerSubscription;

  @override
  void onInit() {
    super.onInit();
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _listenForRideOffers(user.uid);
      } else {
        _stopListeningForOffers();
      }
    });
  }

  /// Arrête l'écoute des offres et réinitialise l'état.
  void _stopListeningForOffers() {
    _offerSubscription?.cancel();
    currentRideOffer.value = null;
    if (kDebugMode) {
      print("[RideService] Arrêt de l'écoute des offres de courses.");
    }
  }

  /// Écoute en temps réel les documents `rideRequests` qui sont proposés au chauffeur.
  void _listenForRideOffers(String driverId) {
    _stopListeningForOffers();

    if (kDebugMode) {
      print("[RideService] Démarrage de l'écoute des offres pour le chauffeur: $driverId");
    }

    final query = _ridesCollection
        .where('status', isEqualTo: 'SEARCHING')
        .where('dispatch.currentOfferedDriverId', isEqualTo: driverId);

    _offerSubscription = query.snapshots().listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        if (kDebugMode) {
          print("[RideService] Offre de course trouvée ! ID: ${snapshot.docs.first.id}");
        }
        // Une offre a été trouvée. On la met dans notre état `currentRideOffer`.
        currentRideOffer.value = RideModel.fromFirestore(snapshot.docs.first as DocumentSnapshot<Map<String, dynamic>>);
      } else {
        // Aucune offre n'est actuellement proposée à ce chauffeur.
        currentRideOffer.value = null;
      }
    }, onError: (error) {
      if (kDebugMode) {
        print("[RideService] Erreur critique d'écoute des offres: $error");
      }
      Get.snackbar('Erreur Réseau', 'Impossible d\'écouter les offres de courses.');
    });
  }

  /// Appelle la Cloud Function 'acceptRide' pour accepter l'offre actuelle.
  Future<void> acceptCurrentOffer() async {
    final rideId = currentRideOffer.value?.id;
    if (rideId == null) {
      if (kDebugMode) print("[RideService] Tentative d'acceptation sans offre.");
      return;
    }

    isProcessingOffer.value = true;
    try {
      final callable = _functions.httpsCallable('acceptRide');
      await callable.call({'rideId': rideId});
      Get.snackbar('Accepté !', 'La course vous a été attribuée. En route !');
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar('Erreur', e.message ?? 'Impossible d\'accepter la course.');
    } catch (e) {
      Get.snackbar('Erreur Inconnue', 'Une erreur inattendue est survenue.');
    } finally {
      isProcessingOffer.value = false;
    }
  }

  /// Appelle la Cloud Function 'refuseRide' pour refuser l'offre actuelle.
  Future<void> refuseCurrentOffer() async {
    final rideId = currentRideOffer.value?.id;
    if (rideId == null) {
      if (kDebugMode) print("[RideService] Tentative de refus sans offre.");
      return;
    }

    isProcessingOffer.value = true;
    try {
      final callable = _functions.httpsCallable('refuseRide');
      await callable.call({'rideId': rideId});
      Get.snackbar('Refusé', 'La recherche continue pour un autre chauffeur.');
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar('Erreur', e.message ?? 'Une erreur est survenue.');
    } catch (e) {
      Get.snackbar('Erreur Inconnue', 'Une erreur inattendue est survenue.');
    } finally {
      isProcessingOffer.value = false;
    }
  }

  @override
  void onClose() {
    super.onClose();
  }
}