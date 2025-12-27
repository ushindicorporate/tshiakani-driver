// lib/app/services/map_service.dart

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:get/get.dart';

import 'driver_location_service.dart';

class DriverMapService extends GetxService {
  final DriverLocationService _locationService = Get.find();
  mapbox.MapboxMap? mapboxMap;

  // Annotations Managers
  mapbox.PointAnnotationManager? rideMarkerManager;
  mapbox.PointAnnotationManager? driverMarkerManager;
  mapbox.PolylineAnnotationManager? polylineManager;
  mapbox.Point? point;

  // Load Images
  Uint8List? pickupIcon;
  Uint8List? destinationIcon;
  Uint8List? driverIcon;

  static DriverMapService get to => Get.find();

  @override
  Future<void> onInit() async {
    super.onInit();
    point = await _waitForInitialLocation();
  }

  Future<void> onMapCreated(mapbox.MapboxMap controller) async {
    mapboxMap = controller;
    await _loadAndRegisterMarkerImages();

    mapboxMap?.scaleBar.updateSettings(mapbox.ScaleBarSettings(enabled: false));
    mapboxMap?.compass.updateSettings(mapbox.CompassSettings(enabled: false));
    mapboxMap?.setCamera(mapbox.CameraOptions(
      zoom: 16,
      padding: mapbox.MbxEdgeInsets(top: 0, left: 0, bottom: 350/2, right: 0)
    ));


    rideMarkerManager = await mapboxMap!.annotations.createPointAnnotationManager();
    driverMarkerManager = await mapboxMap!.annotations.createPointAnnotationManager();
    polylineManager = await mapboxMap!.annotations.createPolylineAnnotationManager();
  }

  Future<mapbox.Point?> _waitForInitialLocation({Duration timeout = const Duration(seconds: 10)}) async {
    final completer = Completer<mapbox.Point?>();
    final locationService = _locationService;

    if (locationService.currentUserPosition.value != null) {
      return mapbox.Point(
        coordinates: mapbox.Position(
          locationService.currentUserPosition.value!.longitude,
          locationService.currentUserPosition.value!.latitude,
        ),
      );
    }

    // On écoute la position jusqu'à ce qu'elle soit dispo
    late Worker worker;
    worker = ever(locationService.currentUserPosition, (position) {
      if (position != null) {
        worker.dispose();
        completer.complete(mapbox.Point(
          coordinates: mapbox.Position(position.longitude, position.latitude),
        ));
      }
    });

    // Si la position ne vient jamais (timeout)
    Future.delayed(timeout, () {
      if (!completer.isCompleted) {
        worker.dispose();
        completer.complete(null);
      }
    });

    return completer.future;
  }

  Future<void> _loadAndRegisterMarkerImages() async {
    if (mapboxMap == null) return;
    try {
      driverIcon = await _loadImageFromAsset('assets/images/car.png');
    } catch (e) {
      if (kDebugMode) {
        print("[MapService] Erreur de chargement d'image: $e");
      }
    }
  }

  Future<Uint8List> _loadImageFromAsset(String path) async {
    final byteData = await rootBundle.load(path);
    final list = byteData.buffer.asUint8List();

    return list;
    // return mapbox.MbxImage.decode(byteDataPixels.buffer.asUint8List());
  }

  // Future<Uint8List> _loadWEBPImageFromAsset(String path) async {
  //   final byteData = await rootBundle.load(path);
  //   final list = byteData.buffer.asUint8List();
  //   final ui.Codec codec = await ui.instantiateImageCodec(list);
  //   final ui.FrameInfo frameInfo = await codec.getNextFrame();
  //   final ui.Image image = frameInfo.image;
  //   final byteDataPixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  //
  //   if (byteDataPixels == null) {
  //     throw Exception("Failed to decode WebP to raw RGBA bytes");
  //   }
  //
  //   return byteDataPixels.buffer.asUint8List();
  //   // return mapbox.MbxImage.decode(byteDataPixels.buffer.asUint8List());
  // }

  void flyTo(mapbox.Point point, {double zoom = 16.0}) {
    mapboxMap?.flyTo(
      mapbox.CameraOptions(center: point, zoom: zoom),
      mapbox.MapAnimationOptions(duration: 1500),
    );
  }

  Future<void> drawRideMarkers(List<mapbox.PointAnnotationOptions> markers) async {
    if (rideMarkerManager == null) return;

    await rideMarkerManager?.deleteAll();
    if (markers.isNotEmpty) {
      await rideMarkerManager?.createMulti(markers);
    }
  }

  Future<void> drawPolyline(List<mapbox.Position> points) async {
    if (polylineManager == null) return;
    await polylineManager?.deleteAll();

    final lineString = mapbox.LineString(coordinates: points);
    await polylineManager!.create(mapbox.PolylineAnnotationOptions(
      geometry: lineString,
      lineColor: 0xFF000000,
      lineWidth: 5.0,
      lineJoin: mapbox.LineJoin.ROUND,
    ));
    _fitCameraToGeometry(lineString.toJson());
  }

  void _fitCameraToGeometry(Map<String, dynamic> geometry) {
    if (mapboxMap == null) return;
    mapboxMap?.cameraForGeometry(
      geometry,
      mapbox.MbxEdgeInsets(top: 100, bottom: 350, left: 50, right: 50),
      null,
      null,
    ).then((camera) => mapboxMap?.flyTo(camera, mapbox.MapAnimationOptions(duration: 1500)));
  }

  Future<void> clearPolyline() async {
    if (polylineManager == null) return;

    await polylineManager?.deleteAll();
  }

  void disposeMapResources() {
    // Cette méthode est appelée quand on quitte un écran qui utilise la carte.
    // Elle remet les managers à null pour que les conditions de garde fonctionnent.
    mapboxMap = null;
    rideMarkerManager = null;
    driverMarkerManager = null;
    polylineManager = null;
  }
}