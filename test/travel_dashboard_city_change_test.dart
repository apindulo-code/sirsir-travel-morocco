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
      final requestedCoordinates = <String, (double, double)>{};

      Future<Map<String, dynamic>> fakeTravelData({
        required double latitude,
        required double longitude,
        required String city,
      }) async {
        requestedCities.add(city);
        requestedCoordinates[city] = (latitude, longitude);
        final isSafi = city == 'آسفي';
        final today = DateTime.now();
        return {
          'weather': {
            'hourly': {
              'time': [
                today.toIso8601String().substring(0, 16),
                today.add(const Duration(hours: 6)).toIso8601String().substring(0, 16),
              ],
              'temperature_2m': [isSafi ? 18 : 23, isSafi ? 19 : 24],
              'relative_humidity_2m': [55, 56],
              'pressure_msl': [1015, 1014],
              'wind_speed_10m': [10, 11],
              'wind_direction_10m': [315, 315],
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
              'time': [
                today.toIso8601String().substring(0, 16),
                today.add(const Duration(hours: 6)).toIso8601String().substring(0, 16),
              ],
              'wave_height': [isSafi ? 0.9 : 0.4, isSafi ? 1.1 : 0.6],
              'wave_direction': [315, 315],
              'wave_period': [8.0, 8.0],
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
      expect(find.text('0.4 m'), findsOneWidget);

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('آسفي').last);
      for (var attempt = 0; attempt < 10; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(requestedCities, contains('آسفي'));
      expect(requestedCoordinates['آسفي'], (32.2994, -9.2372));
      expect(requestedCoordinates['آسفي'], isNot((33.5731, -7.5898)));
            expect(find.text('18°'), findsOneWidget);
      expect(find.text('0.9 m'), findsAtLeastNWidgets(1));
      expect(find.text('23°'), findsNothing);
      expect(find.text('0.4 m'), findsNothing);
      expect(find.textContaining('تعذر جلب البيانات'), findsNothing);
      expect(find.textContaining('لا يوجد اتصال حالياً'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'shows the safe error state when the injected travel payload is incomplete',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TickerMode(
              enabled: false,
              child: TravelDashboard(
                language: 'ar',
                useMockData: false,
                dataLoader: ({
                  required double latitude,
                  required double longitude,
                  required String city,
                }) async => <String, dynamic>{},
              ),
            ),
          ),
        ),
      );

      for (var attempt = 0; attempt < 10; attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.textContaining('تعذر جلب البيانات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

}
