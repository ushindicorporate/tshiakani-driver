import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'app/routes/app_pages.dart';
import 'app/services/api_service.dart';
import 'app/services/auth_services.dart';
import 'app/services/driver_location_service.dart';
import 'app/services/driver_map_service.dart';
import 'app/services/location_permission_service.dart';
import 'app/services/map_wrapper_service.dart';
import 'app/services/ride_service.dart';
import 'app/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  try {
    await _initializeServices();
    runApp(const MyApp());
  } catch (e, stack) {
    _runFallbackApp(e, stack);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Toleka Pro',
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        _setSystemUIOverlayStyle(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.0)
          ),
          child: child!,
        );
      },
    );
  }

  void _setSystemUIOverlayStyle(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: brightness == Brightness.light
          ? Brightness.dark
          : Brightness.light,
    ));
  }
}

Future<void> _initializeServices() async {
  await _initMapbox();
  await _initFirebase();
  _registerServices();
}

Future<void> _initMapbox() async {
  try {
    MapboxOptions.setAccessToken("pk.eyJ1IjoiYW50b3N0aXVzaGluZGkiLCJhIjoiY21hOG5qYmJjMWUxbDJxcXppYnkwZHZwNCJ9.9Gnm6R1Pa-BY9S96bs9vbg");
  } catch (e) {
    throw Exception("Erreur d'initialisation Mapbox: $e");
  }
}

Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.playIntegrity,
      appleProvider: AppleProvider.debug, // Remplacez par .appAttest en prod
    );
  } catch (e) {
    throw Exception("Erreur Firebase: $e");
  }
}

void _runFallbackApp(dynamic error, StackTrace stack) {
  debugPrint("ERREUR CRITIQUE: $error\n$stack");
  runApp(MaterialApp(
    home: Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 50, color: Colors.red),
            SizedBox(height: 20),
            Text("Service temporairement indisponible"),
            Text("Veuillez réessayer plus tard", style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    ),
  ));
}

void _registerServices() {
  final services = {
    ApiService(): true,
    AuthService(): true,
    LocationPermissionService(): GetPlatform.isMobile,
    DriverLocationService(): GetPlatform.isMobile,
    DriverMapService(): true,
    RideService(): true,
    MapWrapperService(): true,
  };

  services.forEach((service, shouldRegister) {
    if (shouldRegister) Get.put(service, permanent: true);
  });
}
