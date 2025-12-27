import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/driver_model.dart';
import '../../routes/app_pages.dart';
import '../../services/auth_services.dart';

/// Un écran servant de menu latéral ou de navigation principale.
class SidebarScreen extends StatelessWidget {
  const SidebarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Récupère une instance de notre service d'authentification pour les données du conducteur
    final AuthService authService = Get.find();
    // Accède au conducteur actuel (peut être null si non chargé)
    final Driver? driver = authService.currentDriver;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- SECTION DU HAUT : BOUTONS ---
              _buildTopBar(),

              const SizedBox(height: 40),

              // --- SECTION CENTRALE : LIENS DE NAVIGATION ---
              _buildNavigationLinks(),

              const Spacer(), // Pousse la section du profil vers le bas

              // --- SECTION DU BAS : PROFIL UTILISATEUR ---
              const Divider(height: 32),
              if (driver != null) _buildProfileSection(driver),
            ],
          ),
        ),
      ),
    );
  }

  /// Construit la barre supérieure avec les boutons 'Fermer' et 'Ajouter un véhicule'.
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Bouton Fermer
        InkWell(
          onTap: () => Get.back(),
          customBorder: const CircleBorder(),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, color: Colors.black54),
          ),
        ),
        // Bouton Ajouter un véhicule
        // OutlinedButton.icon(
        //   onPressed: () {},
        //   icon: const Icon(Icons.add, size: 20),
        //   label: const Text('Ajouter un véhicule'),
        //   style: OutlinedButton.styleFrom(
        //     foregroundColor: Colors.black,
        //     shape: const StadiumBorder(),
        //     side: BorderSide(color: Colors.grey.shade300),
        //   ),
        // )
      ],
    );
  }

  /// Construit la liste des liens de navigation.
  Widget _buildNavigationLinks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildNavigationItem('Activité des courses', onTap: () { Get.offNamed(Routes.rideActivity); }),
        _buildNavigationItem('Portefeuille', onTap: () {}),
        _buildNavigationItem('Notifications', onTap: () {}),
        _buildNavigationItem('Aide', onTap: () {}),
        _buildNavigationItem('Paramètres', onTap: () {}),
      ],
    );
  }

  /// Méthode d'aide pour créer une seule ligne de navigation.
  Widget _buildNavigationItem(String title, {required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: InkWell(
        onTap: onTap,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// Construit la section du profil en bas de l'écran.
  Widget _buildProfileSection(Driver driver) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 28,
        // Afficher une image de profil si disponible, sinon des initiales
        backgroundImage: driver.profilePictureUrl != null
            ? NetworkImage(driver.profilePictureUrl!)
            : null,
        child: driver.profilePictureUrl == null
            ? const Icon(Icons.person)
            : null,
      ),
      title: Row(
        children: [
          Text(driver.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          // "Chip" pour la note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.black, size: 14),
                const SizedBox(width: 4),
                Text(
                  driver.rating.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
          )
        ],
      ),
      subtitle: Text(driver.phoneNumber, style: TextStyle(color: Colors.grey.shade600)),
    );
  }
}