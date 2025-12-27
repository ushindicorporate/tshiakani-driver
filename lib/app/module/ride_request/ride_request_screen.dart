import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/ride_service.dart';
import 'ride_request_controller.dart';

class RideRequestScreen extends GetView<RideRequestController> {
  const RideRequestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Le bouton pour rejeter en haut à gauche
          Positioned(
            top: 50,
            left: 20,
            child: FloatingActionButton(
              heroTag: 'reject_ride_button',
              onPressed: controller.rejectAndClose,
              backgroundColor: Colors.white,
              elevation: 4,
              child: const Icon(Icons.close, color: Colors.black, size: 30),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: _buildRideInfoPanel(context),
          ),
        ],
      ),
    );
  }

  Widget _buildRideInfoPanel(BuildContext context) {
    final rideService = Get.find<RideService>();
    final ride = rideService.pendingRides.value.isNotEmpty ? rideService.pendingRides.value.first : null;

    return Container(
      margin: const EdgeInsets.all(12.0),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.1 * 255).toInt()),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // --- LIGNE 1 : Durée vers le passager & Prix de la course ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Durée (gérée par le contrôleur)
              Obx(() => Text.rich(
                TextSpan(
                    text: '${controller.durationToPickup.value}',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                    children: const [
                      TextSpan(text: ' min', style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal)),
                    ]
                ),
              )),
              // Prix
              Text(
                '${ride?.estimatedPrice.toStringAsFixed(2)} CDF',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green.shade700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Temps estimé pour rejoindre le passager',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),

          // --- LIGNE 2 : Itinéraire avec infos passager ---
          Row(
            children: [
              // Colonne des icônes de route
              Column(
                children: [
                  const Icon(Icons.my_location, color: Colors.blue, size: 24),
                  // Ligne de pointillés
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                    child: Column(
                      children: List.generate(4, (index) => Container(
                        width: 1, height: 4,
                        margin: const EdgeInsets.only(bottom: 2),
                        color: Colors.grey.shade300,
                      )),
                    ),
                  ),
                  const Icon(Icons.flag, color: Colors.red, size: 24),
                ],
              ),
              const SizedBox(width: 12),
              // Colonne des adresses
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRouteInfo('Départ', ride!.pickupLocation.address),
                    const SizedBox(height: 16),
                    _buildRouteInfo('Destination', ride.destinationLocation.address),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Colonne infos passager
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // --- C'EST ICI QUE LE TIMER EST INTÉGRÉ ---
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // L'anneau de progression circulaire
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: Obx(
                              () => CircularProgressIndicator(
                            // La valeur va de 1.0 (plein) à 0.0 (vide)
                            value: controller.countdown.value / RideRequestController.countdownDuration,
                            strokeWidth: 5,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.deepOrange),
                            backgroundColor: Colors.grey.shade200,
                          ),
                        ),
                      ),
                      // L'avatar du passager
                      const CircleAvatar(
                        radius: 28,
                        backgroundImage: NetworkImage('https://i.pravatar.cc/150'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // La note du passager
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, color: Colors.yellow, size: 14),
                        SizedBox(width: 4),
                        Text('4.4', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),

            ],
          ),
          const SizedBox(height: 20),

          // --- BOUTON D'ACCEPTATION ---
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline, color: Colors.white),
              onPressed: controller.acceptAndClose,
              label: const Text('Accepter la Course', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRouteInfo(String title, String address) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          address,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}