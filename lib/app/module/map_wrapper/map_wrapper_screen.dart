import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../services/driver_map_service.dart';
import '../home/home_screen.dart';
import '../../services/map_wrapper_service.dart';
import '../ride_request/ride_request_screen.dart';

class MapWrapperScreen extends StatefulWidget {
  const MapWrapperScreen({super.key});

  @override
  State<MapWrapperScreen> createState() => _MapWrapperScreenState();
}

class _MapWrapperScreenState extends State<MapWrapperScreen> {
  final DriverMapService mapService = Get.find();
  final MapWrapperService controller = Get.find();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. LA CARTE PERSISTANTE
          // Ce MapWidget ne sera créé qu'UNE SEULE FOIS.
          MapWidget(
            key: const ValueKey("persistent_map"), // Une clé pour aider Flutter
            onMapCreated: mapService.onMapCreated,
          ),
          Obx(() => AnimatedSwitcher(
            duration: Duration(milliseconds: 500),
            transitionBuilder: (child, animation) => SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0.0, 1.0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
            child: _buildPanel(controller.currentPage.value),
          )),
        ],
      ),
    );
  }

  Widget _buildPanel(MapPage page) {
    switch (page) {
      case MapPage.home:
        return const HomeScreen(key: ValueKey("home"));
      case MapPage.rideRequest:
        return const RideRequestScreen(key: ValueKey("trip"));
      }
  }
}