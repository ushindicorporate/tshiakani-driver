import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../models/ride_model.dart';

class RideActivityController extends GetxController {
  // --- VARIABLES D'ÉTAT ---
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final RxBool isLoading = true.obs;
  final dailyActivities = [];

  // --- PROPRIÉTÉS CALCULÉES ---
  String get selectedWeekRange {
    final startOfWeek = selectedDate.value.subtract(Duration(days: selectedDate.value.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    return "${DateFormat('d MMM').format(startOfWeek)} - ${DateFormat('d MMM').format(endOfWeek)}";
  }

  @override
  void onInit() {
    super.onInit();
    fetchRideData();
  }

  /// Simule la récupération et le groupement des données.
  Future<void> fetchRideData() async {
    isLoading.value = true;
    await Future.delayed(const Duration(seconds: 1)); // Simule un appel réseau

    // -- Scénario 2: Aucune activité --
    // dailyActivities.value = [];

    isLoading.value = false;
  }

  // Change la semaine sélectionnée
  void previousWeek() => selectedDate.value = selectedDate.value.subtract(const Duration(days: 7));
  void nextWeek() => selectedDate.value = selectedDate.value.add(const Duration(days: 7));
}