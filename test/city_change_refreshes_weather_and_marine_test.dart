import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'changing Casablanca to Safi refreshes weather and marine data',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'travel_city': 'الدار البيضاء',
      });
      final requestedCities = <String>[];

      Future<Map<String, dynamic>> fakeTravelData({
        required double latitude,
        required double longitude,
        required String city,
      }) async {
        requestedCities.add(city);
        final isSafi = city == 'آسفي';
        final today = DateTime.now();
        return {
          'weather': {
            'hourly': {
              'time': List.generate(
                48,
                (index) => DateTime(today.year, today.month, today.day)
                    .add(Duration(hours: index))
                    .toIso8601String()
                    .substring(0, 16),
              ),
            },
            'current': {
              'temperature_2m': isSafi ? 18 : 23,
              'relative_humidity_2m': 55,
              'precipitation': 0,
              'weather_code': 1,
              'wind_speed_10m': 10,
              'pressure_msl': 1015,
            },
            'daily': {
              'time': List.generate(
                5,
                (index) => today
                    .add(Duration(days: index))
                    .toIso8601String()
                    .substring(0, 10),
              ),
              'weather_code': [1, 2, 0, 3, 1],
              'temperature_2m_min': [14, 15, 13, 14, 15],
              'temperature_2m_max': [22, 23, 21, 22, 23],
              'precipitation_probability_max': [0, 5, 0, 10, 0],
              'wind_speed_10m_max': [16, 18, 15, 20, 17],
              'pressure_msl_mean': [1015, 1014, 1016, 1013, 1015],
            },
          },
          'prayer': {
            'timings': {
              'Fajr': '05:30',
              'Dhuhr': '12:20',
              'Asr': '15:30',
              'Maghrib': '18:05',
              'Isha': '19:25',
            },
          },
          'sea': {
            'hourly': {
              'time': List.generate(
                48,
                (index) => DateTime(today.year, today.month, today.day)
                    .add(Duration(hours: index))
                    .toIso8601String()
                    .substring(0, 16),
              ),
              'wave_height': List<double>.filled(48, isSafi ? 0.9 : 0.4),
              'wave_direction': List<double>.filled(48, isSafi ? 225 : 315),
              'wave_period': List<double>.filled(48, 8),
              'sea_level_height_msl': List<double>.filled(48, 0.1),
            },
            'current': {'wave_height': isSafi ? 0.9 : 0.4, 'wave_period': 8},
            'daily': {'wave_height_max': [0.8, 0.9, 0.7]},
            'tide_extremes': {
              'high': {
                'value': 0.42,
                'time': today.add(const Duration(hours: 8)).toIso8601String(),
              },
              'low': {
                'value': -0.18,
                'time': today.add(const Duration(hours: 17)).toIso8601String(),
              },
              'fish_activity_estimate': 'moderate',
            },
          },
        };
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TickerMode(
              enabled: false,
              child: SingleChildScrollView(
                child: TravelDashboard(
                  language: 'ar',
                  useMockData: false,
                  dataLoader: fakeTravelData,
                ),
              ),
            ),
          ),
        ),
      );
      // Use bounded pumps because the dashboard owns a repeating news ticker.
      for (var attempt = 0; attempt < 10; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(requestedCities, contains('الدار البيضاء'));
      expect(find.text('23°'), findsOneWidget);
      final initialWaveHeight = tester.widget<Text>(
        find.byKey(const ValueKey('marine-wave-height')),
      ).data;

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('آسفي').last);
      for (var attempt = 0; attempt < 10; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(requestedCities, contains('آسفي'));
      expect(find.text('18°'), findsOneWidget);
      final updatedWaveHeight = tester.widget<Text>(
        find.byKey(const ValueKey('marine-wave-height')),
      ).data;
      expect(updatedWaveHeight, isNot(initialWaveHeight));
      expect(updatedWaveHeight, '0.9 m');
      expect(find.text('23°'), findsNothing);
      expect(find.textContaining('تعذر جلب البيانات'), findsNothing);
      expect(find.textContaining('لا يوجد اتصال حالياً'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );


  testWidgets('Dakhla keeps weather and prayer when marine data is unavailable', (tester) async {
    SharedPreferences.setMockInitialValues({});
    double? requestedLatitude;
    double? requestedLongitude;
    String? requestedCity;

    Future<Map<String, dynamic>> dakhlaWeatherOnly({
      required double latitude,
      required double longitude,
      required String city,
    }) async {
      requestedLatitude = latitude;
      requestedLongitude = longitude;
      requestedCity = city;
      final today = DateTime.now();
      return {
        'weather': {
          'current': {'temperature_2m': 21, 'relative_humidity_2m': 60, 'precipitation': 0, 'weather_code': 0, 'wind_speed_10m': 14, 'pressure_msl': 1012},
          'daily': {
            'time': List.generate(5, (i) => today.add(Duration(days: i)).toIso8601String().substring(0, 10)),
            'weather_code': [0, 1, 2, 3, 0],
            'temperature_2m_min': [15, 16, 14, 15, 16],
            'temperature_2m_max': [24, 25, 23, 24, 25],
            'precipitation_probability_max': [0, 5, 0, 10, 0],
            'wind_speed_10m_max': [18, 19, 16, 20, 17],
          },
        },
        'prayer': {'timings': {'Fajr': '05:30', 'Dhuhr': '12:20', 'Asr': '15:30', 'Maghrib': '18:05', 'Isha': '19:25'}},
        'sea': null,
      };
    }

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: TickerMode(
      enabled: false,
      child: SingleChildScrollView(child: TravelDashboard(
        language: 'ar', initialCity: 'الداخلة', dataLoader: dakhlaWeatherOnly,
      )),
    ))));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(requestedCity, 'الداخلة');
    expect(requestedLatitude, closeTo(23.6848, 0.00001));
    expect(requestedLongitude, closeTo(-15.9580, 0.00001));
    expect(find.text('21°'), findsOneWidget);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    expect(find.text('تعذر تحميل بيانات البحر. أعد المحاولة.'), findsOneWidget);
    expect(find.textContaining('تعذر جلب البيانات'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

}
