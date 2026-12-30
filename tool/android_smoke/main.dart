import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  app.appLanguage.value = 'ar';
  app.firebaseReady = false;
  runApp(const app.SirSirApp(
    useMockData: true,
    showTravelDashboard: false,
  ));
}
