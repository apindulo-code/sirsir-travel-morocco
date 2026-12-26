import 'dart:convert';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'widget_data_service.dart';

/// Refreshes the widget from the city actually selected and persisted by
/// TravelDashboard under the SharedPreferences key "travel_city".
class BackgroundService {
  BackgroundService._();

  static const String taskName = 'sirsir.weather.refresh';
  static const String uniqueTaskName = 'sirsir-weather-refresh';

  /// Policy required to replace legacy periodic-work input data on upgrades.
  @visibleForTesting
  static const ExistingPeriodicWorkPolicy periodicWorkPolicy =
      ExistingPeriodicWorkPolicy.update;

  static const Map<String, List<double>> _cityCoordinates = {
    'طنجة': [35.7595, -5.8340], 'تطوان': [35.5889, -5.3626],
    'المضيق': [35.6850, -5.3250], 'مرتيل': [35.6167, -5.2750],
    'الرباط': [34.0209, -6.8416], 'الدار البيضاء': [33.5731, -7.5898],
    'المحمدية': [33.6866, -7.3830], 'الجديدة': [33.2316, -8.5007],
    'آسفي': [32.2994, -9.2372], 'الصويرة': [31.5085, -9.7595],
    'أكادير': [30.4278, -9.5981], 'مراكش': [31.6295, -7.9811],
    'فاس': [34.0331, -5.0003], 'مكناس': [33.8935, -5.5473],
    'وجدة': [34.6814, -1.9086], 'الناظور': [35.1681, -2.9335],
    'الحسيمة': [35.2517, -3.9372], 'شفشاون': [35.1688, -5.2636],
    'العرائش': [35.1932, -6.1561], 'القنيطرة': [34.2610, -6.5802],
    'بني ملال': [32.3373, -6.3498], 'خريبكة': [32.8811, -6.9063],
    'ورزازات': [30.9335, -6.9370], 'العيون': [27.1536, -13.2033],
    'الداخلة': [23.6848, -15.9570],
  };

  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: kDebugMode,
    );
    await Workmanager().registerPeriodicTask(
      uniqueTaskName,
      taskName,
      frequency: const Duration(hours: 3),
      constraints: Constraints(networkType: NetworkType.connected),
      // UPDATE replaces the stored periodic request specification, including
      // its task-name input data, while preserving the original schedule.
      // This migrates installs that registered the task with older plugin keys.
      existingWorkPolicy: periodicWorkPolicy,
    );
  }

  static String conditionForCode(num? value, {String language = 'ar'}) {
    final code = value?.toInt() ?? -1;
    final arabic = code == 0
        ? 'صحو'
        : code >= 1 && code <= 3
            ? 'غائم'
            : code == 45 || code == 48
                ? 'ضباب'
                : code >= 51 && code <= 67
                    ? 'رذاذ أو أمطار'
                    : code >= 71 && code <= 86
                        ? 'ثلوج'
                        : code >= 95
                            ? 'عواصف رعدية'
                            : 'متغير';
    const translations = <String, List<String>>{
      'صحو': ['Clear', 'Ciel dégagé', 'Despejado'],
      'غائم': ['Cloudy', 'Nuageux', 'Nublado'],
      'ضباب': ['Fog', 'Brouillard', 'Niebla'],
      'رذاذ أو أمطار': ['Drizzle or rain', 'Bruine ou pluie', 'Llovizna o lluvia'],
      'ثلوج': ['Snow', 'Neige', 'Nieve'],
      'عواصف رعدية': ['Thunderstorms', 'Orages', 'Tormentas'],
      'متغير': ['Variable', 'Variable', 'Variable'],
    };
    final index = const {'en': 0, 'fr': 1, 'es': 2}[language] ?? -1;
    return index < 0 ? arabic : translations[arabic]![index];
  }

  static String _localizedCity(String city, String language) {
    const names = <String, List<String>>{
      'طنجة': ['Tangier', 'Tanger', 'Tánger'], 'تطوان': ['Tetouan', 'Tétouan', 'Tetuán'],
      'المضيق': ['Mdiq', 'M’diq', 'Mdiq'], 'مرتيل': ['Martil', 'Martil', 'Martil'],
      'العرائش': ['Larache', 'Larache', 'Larache'], 'القنيطرة': ['Kenitra', 'Kénitra', 'Kenitra'],
      'الرباط': ['Rabat', 'Rabat', 'Rabat'], 'الدار البيضاء': ['Casablanca', 'Casablanca', 'Casablanca'],
      'المحمدية': ['Mohammedia', 'Mohammedia', 'Mohammedia'], 'الجديدة': ['El Jadida', 'El Jadida', 'El Jadida'],
      'آسفي': ['Safi', 'Safi', 'Safi'], 'الصويرة': ['Essaouira', 'Essaouira', 'Essaouira'],
      'أكادير': ['Agadir', 'Agadir', 'Agadir'], 'مراكش': ['Marrakech', 'Marrakech', 'Marrakech'],
      'بني ملال': ['Beni Mellal', 'Béni Mellal', 'Beni Mellal'], 'خريبكة': ['Khouribga', 'Khouribga', 'Khouribga'],
      'فاس': ['Fez', 'Fès', 'Fez'], 'مكناس': ['Meknes', 'Meknès', 'Mequinez'],
      'وجدة': ['Oujda', 'Oujda', 'Uchda'], 'الناظور': ['Nador', 'Nador', 'Nador'],
      'الحسيمة': ['Al Hoceima', 'Al Hoceïma', 'Alhucemas'], 'شفشاون': ['Chefchaouen', 'Chefchaouen', 'Chauen'],
      'ورزازات': ['Ouarzazate', 'Ouarzazate', 'Ouarzazate'], 'العيون': ['Laayoune', 'Laâyoune', 'El Aaiún'],
      'الداخلة': ['Dakhla', 'Dakhla', 'Dajla'],
    };
    final index = const {'en': 0, 'fr': 1, 'es': 2}[language] ?? -1;
    return index < 0 ? city : (names[city]?[index] ?? city);
  }

  static Future<bool> refreshWeather({http.Client? client}) async {
    final httpClient = client ?? http.Client();
    try {
      final preferences = await SharedPreferences.getInstance();
      final language = preferences.getString('app_language') ?? 'ar';
      final savedCity = preferences.getString('travel_city');
      final city = savedCity != null && _cityCoordinates.containsKey(savedCity)
          ? savedCity
          : 'الدار البيضاء';
      final savedLatitude = preferences.getDouble('travel_latitude');
      final savedLongitude = preferences.getDouble('travel_longitude');
      final hasSavedCoordinates = savedLatitude != null &&
          savedLongitude != null &&
          savedLatitude.isFinite &&
          savedLongitude.isFinite &&
          savedLatitude >= -90 &&
          savedLatitude <= 90 &&
          savedLongitude >= -180 &&
          savedLongitude <= 180;
      final coordinates = hasSavedCoordinates
          ? <double>[savedLatitude, savedLongitude]
          : _cityCoordinates[city]!;
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': coordinates[0].toString(),
        'longitude': coordinates[1].toString(),
        'current': 'temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m',
        'timezone': 'auto',
      });
      final response = await httpClient.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return false;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> ||
          decoded['current'] is! Map<String, dynamic>) {
        return false;
      }
      final current = decoded['current'] as Map<String, dynamic>;
      final temperature = current['temperature_2m'];
      final wind = current['wind_speed_10m'];
      if (temperature is! num || wind is! num) return false;

      await WidgetDataService.update(
        city: _localizedCity(city, language),
        temperature: WidgetDataService.formatTemperature(temperature),
        condition: conditionForCode(current['weather_code'] as num?, language: language),
        wind: WidgetDataService.formatWindSpeed(wind),
        updatedAt: DateTime.now().toLocal().toString().substring(0, 16),
      );
      await preferences.setInt(
        'sirsir_weather_background_last_success',
        DateTime.now().millisecondsSinceEpoch,
      );
      return true;
    } catch (error, stack) {
      debugPrint('SirSir background weather refresh failed: $error');
      debugPrint('SirSir background weather refresh stack: $stack');
      return false;
    } finally {
      if (client == null) httpClient.close();
    }
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    if (task != BackgroundService.taskName) return true;
    return BackgroundService.refreshWeather();
  });
}
