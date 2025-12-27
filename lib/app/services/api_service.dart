import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class RouteDetails {
  final int durationInMinutes;
  final double distanceInKm;
  final String encodedPolyline;

  RouteDetails({
    required this.durationInMinutes,
    required this.distanceInKm,
    required this.encodedPolyline,
  });
}

class ApiService extends GetxService {
  late final Dio _dio;

  final String _baseUrl = 'https://toleka-panel.vercel.app/api';

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10), // Délai d'attente de 10s
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(LogInterceptor(responseBody: true, requestBody: true));
  }

  /// Calcule un Geohash à partir de coordonnées GPS via notre backend.
  Future<String> getGeohashFromCoordinates(GeoPoint coordinates) async {
    const endpoint = '/geocode/geohash';
    try {
      final response = await _dio.post(
        endpoint,
        data: {
          'latitude': coordinates.latitude,
          'longitude': coordinates.longitude,
        },
      );

      // La réponse de notre API contient { success: true, geohash: '...' }
      return response.data['geohash'] as String;

    } on DioException catch (e) {
      if (e.response != null) {
        if (kDebugMode) {
          print(e);
          print("[ApiService] Erreur Dio lors du calcul du geohash: ${e.response?.data}");
        }
      }
      // Il est CRUCIAL de renvoyer une erreur ici pour que la commande de course échoue proprement
      throw Exception('Impossible de préparer la localisation pour la commande.');
    } catch (e) {
      if (kDebugMode) {
        print("[ApiService] Erreur inattendue lors du calcul du geohash: $e");
      }
      throw Exception('Une erreur inconnue est survenue.');
    }
  }

  Future<RouteDetails?> getRouteDetails(Position from, Position to) async {
    try {
      final response = await _dio.post(
        '/directions',
        data: {
          'start': {'lat': from.lat, 'lng': from.lng},
          'destination': {'lat': to.lat, 'lng': to.lng},
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;

        final int durationInMinutes = (data['duration']['value'] / 60).ceil();
        final double distanceInKm = data['distance']['value'] / 1000;

        return RouteDetails(
          durationInMinutes: durationInMinutes,
          distanceInKm: distanceInKm,
          encodedPolyline: data['polyline'], // La polyline déjà encodée
        );
      }
      return null;
    } on DioException catch (e) {
      if (kDebugMode) {
        print("[ApiService] Erreur Dio: ${e.response?.data ?? e.message}");
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print("[ApiService] Erreur inattendue: $e");
      }
      return null;
    }
  }
}