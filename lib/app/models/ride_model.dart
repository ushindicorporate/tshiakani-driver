// lib/app/data/models/ride_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class LocationData {
  final String geohash;
  final GeoPoint geoPoint;
  final String address;

  LocationData({
    required this.geohash,
    required this.geoPoint,
    required this.address,
  });

  Map<String, dynamic> toJsonForCreation() {
    return {
      'geohash': geohash,
      'geoPoint': geoPoint,
      'address': address,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'geohash': geohash,
      'geoPoint': geoPoint,
      'address': address,
    };
  }

  LocationData copyWith({
    String? geohash,
    GeoPoint? geoPoint,
    String? address,
  }) {
    return LocationData(
      geohash: geohash ?? this.geohash,
      geoPoint: geoPoint ?? this.geoPoint,
      address: address ?? this.address,
    );
  }
}

class Dispatch {
  final List<String> potentialDrivers;
  final List<String> contactedDrivers;
  final String currentOfferedDriverId;
  final DateTime offerExpiresAt;
  final String? lastError;

  Dispatch({
    required this.potentialDrivers,
    required this.contactedDrivers,
    required this.currentOfferedDriverId,
    required this.offerExpiresAt,
    required this.lastError,
  });

  Map<String, dynamic> toJsonForCreation() {
    return {
      'potentialDrivers': potentialDrivers,
      'contactedDrivers': contactedDrivers,
      'currentOfferedDriverId': currentOfferedDriverId,
      'offerExpiresAt': offerExpiresAt,
      'lastError': lastError,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'potentialDrivers': potentialDrivers,
      'contactedDrivers': contactedDrivers,
      'currentOfferedDriverId': currentOfferedDriverId,
      'offerExpiresAt': offerExpiresAt,
      'lastError': lastError,
    };
  }

  Dispatch copyWith({
    List<String>? potentialDrivers,
    List<String>? contactedDrivers,
    String? currentOfferedDriverId,
    DateTime? offerExpiresAt,
    String? lastError,
  }) {
    return Dispatch(
      potentialDrivers: potentialDrivers ?? this.potentialDrivers,
      contactedDrivers: contactedDrivers ?? this.contactedDrivers,
      currentOfferedDriverId: currentOfferedDriverId ?? this.currentOfferedDriverId,
      offerExpiresAt: offerExpiresAt ?? this.offerExpiresAt,
      lastError: lastError ?? this.lastError,
    );
  }
}

class RideModel {
  final String? id; // L'ID du document de la course dans Firestore
  final String riderId; // L'UID du passager qui a demandé la course
  final LocationData pickupLocation;
  final LocationData destinationLocation;
  final double estimatedPrice; // Prix estimé de la course
  final String status; // "PENDING" | "SEARCHING" | "ACCEPTED" | "ONGOING" | "COMPLETED" | "CANCELLED" | "FAILED",
  final Dispatch dispatch;
  final DateTime createdAt; // Timestamp de la création de la demande

  final String vehicleType;
  final int distance; // en mètres
  final int duration; // en secondes

  // Informations qui peuvent être ajoutées plus tard
  final String? assignedDriverId; // L'UID du conducteur assigné à cette course
  final DateTime? acceptedAt; // Timestamp de l'acceptation par le conducteur
  final DateTime? startedAt; // Timestamp du début de la course
  final DateTime? completedAt; // Timestamp de la fin de la course
  final DateTime? cancelledAt; // Timestamp de l'annulation de la course

  final String encodedPolyline;

  RideModel({
    this.id,
    required this.riderId,
    required this.pickupLocation,
    required this.destinationLocation,
    required this.estimatedPrice,
    required this.status,
    required this.dispatch,
    required this.vehicleType,
    required this.distance,
    required this.duration,
    required this.createdAt,
    this.assignedDriverId,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    required this.encodedPolyline,
  });

  Map<String, dynamic> toJsonForCreation() {
    return {
      'riderId': riderId,
      'pickupLocation': pickupLocation,
      'destinationLocation': destinationLocation,
      'estimatedPrice': estimatedPrice,
      'status': status,
      'dispatch': dispatch,
      'vehicleType': vehicleType,
      'distance': distance,
      'duration': duration,
      'createdAt': FieldValue.serverTimestamp(), // Géré par le serveur
      'assignedDriverId': null,
      'encodedPolyline': encodedPolyline,
    };
  }

  /// Convertit un objet RideModel en une Map<String, dynamic> pour Firestore.
  Map<String, dynamic> toJson() {
    return {
      'riderId': riderId,
      'pickupLocation': pickupLocation,
      'destinationLocation': destinationLocation,
      'estimatedPrice': estimatedPrice,
      'status': status,
      'dispatch': dispatch,
      'createdAt': createdAt,
      'assignedDriverId': assignedDriverId,
      'acceptedAt': acceptedAt,
      'startedAt': startedAt,
      'completedAt': completedAt,
      'cancelledAt': cancelledAt,
      'vehicleType': vehicleType,
      'duration': duration,
      'distance': distance,
    };
  }

  /// Crée un objet RideModel à partir d'un DocumentSnapshot de Firestore.
  factory RideModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw "Le document de la course est vide ou n'existe pas !";
    }

    return RideModel(
      id: doc.id,
      riderId: data['riderId'] ?? '',
      pickupLocation: data['pickupLocation'] as LocationData,
      destinationLocation: data['destinationLocation'] as LocationData,
      estimatedPrice: (data['estimatedPrice'] ?? 0.0).toDouble(),
      status: data['status'] ?? 'pending',
      dispatch: data['dispatch'] as Dispatch,
      createdAt: (data['createdAt'] as Timestamp? ?? Timestamp.now()).toDate(),
      assignedDriverId: data['assignedDriverId'] as String?,
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
      startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      cancelledAt: (data['cancelledAt'] as Timestamp?)?.toDate(),
      vehicleType: data['vehicleType'] ?? 'standard', // Valeur par défaut
      distance: data['distance'] ?? 0,
      duration: data['duration'] ?? 0,
      encodedPolyline: data['encodedPolyline'] ?? '',
    );
  }

  /// Crée une nouvelle instance de RideModel avec des valeurs potentiellement modifiées.
  RideModel copyWith({
    String? id,
    String? riderId,
    LocationData? pickupLocation,
    LocationData? destinationLocation,
    double? estimatedPrice,
    String? status,
    Dispatch? dispatch,
    DateTime? createdAt,
    String? assignedDriverId,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    String? vehicleType,
    int? duration,
    int? distance,
    String? encodedPolyline,
  }) {
    return RideModel(
      id: id ?? this.id,
      riderId: riderId ?? this.riderId,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      destinationLocation: destinationLocation ?? this.destinationLocation,
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      status: status ?? this.status,
      dispatch: dispatch ?? this.dispatch,
      createdAt: createdAt ?? this.createdAt,
      assignedDriverId: assignedDriverId ?? this.assignedDriverId,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      vehicleType: vehicleType ?? this.vehicleType,
      duration: duration ?? this.duration,
      distance: distance ?? this.distance,
      encodedPolyline: encodedPolyline ?? this.encodedPolyline,
    );
  }
}