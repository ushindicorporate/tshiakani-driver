import 'package:cloud_firestore/cloud_firestore.dart';

import '../module/driver_preferences/driver_preferences_model.dart';

class Vehicle {
  final String? model;
  final String? mark;
  final String? color;
  final String? licensePlate;
  final String? year;

  Vehicle({
    this.model,
    this.mark,
    this.color,
    this.licensePlate,
    this.year
  });

  factory Vehicle.fromMap(Map<String, dynamic>? map) {
    if (map == null) return Vehicle();
    return Vehicle(
      model: map['model'] ?? '',
      mark: map['mark'] ?? '',
      color: map['color'] ?? '',
      licensePlate: map['licensePlate'] ?? '',
      year: map['year'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'model': model,
      'mark': mark,
      'color': color,
      'licensePlate': licensePlate,
      'year': year,
    };
  }

  Vehicle copyWith({
    String? model,
    String? mark,
    String? color,
    String? licensePlate,
    String? year,
  }) {
    return Vehicle(
      model: model ?? this.model,
      mark: mark ?? this.mark,
      color: color ?? this.color,
      licensePlate: licensePlate ?? this.licensePlate,
      year: year ?? this.year,
    );
  }
}

class Presence {
  final String status; // ONLINE | OFFLINE | ON_RIDE
  final DateTime? lastSeen;

  Presence({
    required this.status,
    this.lastSeen,
  });

  factory Presence.fromMap(Map<String, dynamic>? map) {
    if (map == null) return Presence(status: "OFFLINE");
    return Presence(
      status: map['status'] ?? 'OFFLINE',
      lastSeen: (map['lastSeen'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'lastSeen': lastSeen,
    };
  }

  Presence copyWith({
    String? status,
    DateTime? lastSeen,
  }) {
    return Presence(
      status: status ?? this.status,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}

class Location {
  final String geohash;
  final GeoPoint geoPoint;
  final double bearing;

  Location({
    required this.geohash,
    required this.geoPoint,
    required this.bearing
  });

  factory Location.fromMap(Map<String, dynamic>? map) {
    if (map == null) return Location(geohash: "", geoPoint: GeoPoint(0, 0), bearing: 0.0);
    return Location(
      geohash: map['geohash'] ?? '',
      geoPoint: map['geoPoint'] as GeoPoint,
      bearing: map['bearing'] ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'geohash': geohash,
      'geoPoint': geoPoint,
      'bearing': bearing
    };
  }

  Location copyWith({
    String? geohash,
    GeoPoint? geoPoint,
    double? bearing,
  }) {
    return Location(
      geohash: geohash ?? this.geohash,
      geoPoint: geoPoint ?? this.geoPoint,
      bearing: bearing ?? this.bearing,
    );
  }
}

class Driver {
  final String id;
  final String fullName;
  final String email; // E-mail utilisé pour l'authentification Firebase en coulisses
  final String phoneNumber;
  String? profilePictureUrl; // URL de l'image de profil (optionnel)
  final bool? profileCompleted;
  final bool? isApproved;
  final DriverPreferences preferences;

  // Informations sur le véhicule
  final Vehicle vehicle;

  // Données opérationnelles et statistiques
  bool isOnline; // Le conducteur est-il en ligne et disponible ?
  GeoPoint? currentLocation; // Sa position géographique actuelle (peut être null si hors ligne ou non initié)
  double rating; // Note moyenne du conducteur
  int totalRides; // Nombre total de courses terminées
  double dailyEarnings; // Gains cumulés pour la journée actuelle

  // --- Données Opérationnelles (changent souvent) ---
  Presence presence;
  String dispatchStatus; // "AVAILABLE" | "BUSY"
  Location location;
  // Timestamps
  final DateTime createdAt; // Date de création du profil
  DateTime? updatedAt; // Date de la dernière mise à jour du profil

  Driver({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.profilePictureUrl,
    this.profileCompleted,
    this.isApproved,
    required this.preferences,
    required this.vehicle,
    this.isOnline = false, // Par défaut, hors ligne
    this.currentLocation,
    this.rating = 5.0, // Par défaut, une note parfaite
    this.totalRides = 0,
    this.dailyEarnings = 0.0, // Par défaut, 0 gains
    required this.presence,
    required this.dispatchStatus,
    required this.location,
    required this.createdAt,
    this.updatedAt,
  });

  /// Utile pour les opérations `set` ou `update`.
  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'profilePictureUrl': profilePictureUrl,
      'profileCompleted': profileCompleted ?? false,
      'isApproved': isApproved ?? false,
      'preferences': preferences.toMap(),
      'vehicle': vehicle.toMap(),
      'isOnline': isOnline,
      'currentLocation': currentLocation,
      'rating': rating,
      'totalRides': totalRides,
      'dailyEarnings': dailyEarnings,
      'presence': presence,
      'dispatchStatus': dispatchStatus,
      'location': location,
      'createdAt': createdAt,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Crée un objet Driver à partir d'un DocumentSnapshot de Firestore.
  /// Utile pour récupérer les données depuis la base de données.
  factory Driver.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw "Le document du conducteur est vide ou n'existe pas !";
    }

    return Driver(
      id: doc.id,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      profilePictureUrl: data['profilePictureUrl'] as String?,
      profileCompleted: data['profileCompleted'] ?? false,
      isApproved: data['isApproved'] ?? false,
      preferences: DriverPreferences.fromMap(data['preferences'] as Map<String, dynamic>?),
      vehicle: data['vehicle'] != null ? Vehicle.fromMap(data['vehicle'] as Map<String, dynamic>) : Vehicle(
        model: '', mark: '', licensePlate: '', color: ''
      ),
      isOnline: data['isOnline'] ?? false,
      currentLocation: data['currentLocation'] as GeoPoint?,
      rating: (data['rating'] ?? 5.0).toDouble(),
      totalRides: (data['totalRides'] ?? 0).toInt(),
      dailyEarnings: (data['dailyEarnings'] ?? 0.0).toDouble(),
      presence: Presence.fromMap(data['presence']),
      dispatchStatus: data['dispatchStatus'] ?? 'AVAILABLE',
      location: Location.fromMap(data['location']),
      // Convertit le Timestamp de Firestore en DateTime
      createdAt: (data['createdAt'] as Timestamp? ?? Timestamp.now()).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Crée une nouvelle instance de Driver avec des valeurs potentiellement modifiées.
  /// Utile pour mettre à jour des propriétés spécifiques sans modifier l'objet original.
  Driver copyWith({
    String? id,
    String? driverID,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? profilePictureUrl,
    bool? profileCompleted,
    bool? isApproved,
    DriverPreferences? preferences,
    Vehicle? vehicle,
    bool? isOnline,
    GeoPoint? currentLocation,
    double? rating,
    int? totalRides,
    double? dailyEarnings,
    Presence? presence,
    String? dispatchStatus,
    Location? location,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Driver(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      preferences: preferences ?? this.preferences,
      vehicle: vehicle ?? this.vehicle,
      isApproved: isApproved ?? this.isApproved,
      isOnline: isOnline ?? this.isOnline,
      currentLocation: currentLocation ?? this.currentLocation,
      rating: rating ?? this.rating,
      totalRides: totalRides ?? this.totalRides,
      dailyEarnings: dailyEarnings ?? this.dailyEarnings,
      presence: presence ?? this.presence,
      dispatchStatus: dispatchStatus ?? this.dispatchStatus,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}