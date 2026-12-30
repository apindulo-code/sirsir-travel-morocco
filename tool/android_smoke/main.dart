import 'package:flutter/material.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  app.appLanguage.value = 'ar';
  app.firebaseReady = false;
  runApp(const app.SirSirApp(
    useMockData: true,
    showTravelDashboard: false,
  ));
}
