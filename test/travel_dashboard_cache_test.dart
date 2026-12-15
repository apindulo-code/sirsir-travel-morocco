import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

const _cacheKey = 'travel_weather_cache_33.57_-7.59';

Map<String, dynamic> _cachedPayload(DateTime savedAt) => {
  'weather': {
    'current': {
      'temperature_2m': 23,
      'relative_humidity_2m': 54,
      'precipitation': 0,
      'weather_code': 1,
      'wind_speed_10m': 12,
      'pressure_msl': 1014,
    },
    'daily': {
      'time': [DateTime.now().toIso8601String().substring(0, 10)],
      'weather_code': [1],
      'temperature_2m_min': [15],
      'temperature_2m_max': [24],
      'precipitation_probability_max': [5],
      'wind_speed_10m_max': [18],
      'pressure_msl_mean': [1014],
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
  'sea': null,
  'savedAt': savedAt.millisecondsSinceEpoch,
};

Future<void> _pumpDashboardWithCache(
  WidgetTester tester,
  DateTime savedAt,
) async {
  SharedPreferences.setMockInitialValues({
    _cacheKey: jsonEncode(_cachedPayload(savedAt)),
  });
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TravelDashboard(
          language: 'ar',
          dataLoader: ({
            required double latitude,
            required double longitude,
            required String city,
          }) async {
            throw StateError('offline test fixture');
          },
          ),
        ),
      ),
    ),
  );
  // Let the post-frame city restore, injected network failure, and cache restore
  // complete without waiting for the continuously animated news ticker.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  await tester.pump(const Duration(milliseconds: 80));
  await tester.pump(const Duration(milliseconds: 80));
}

void main() {
  test('weather cache accepts only timestamps from now through six hours ago', () {
    final now = DateTime.now();
    expect(isTravelWeatherCacheFresh(now.subtract(const Duration(hours: 2)), now), isTrue);
    expect(isTravelWeatherCacheFresh(now.subtract(const Duration(hours: 6)), now), isTrue);
    expect(isTravelWeatherCacheFresh(now.subtract(const Duration(hours: 6, seconds: 1)), now), isFalse);
    expect(isTravelWeatherCacheFresh(now.subtract(const Duration(hours: 7)), now), isFalse);
    expect(isTravelWeatherCacheFresh(now.add(const Duration(minutes: 1)), now), isFalse);
  });

  testWidgets('rejects a seven-hour-old weather cache in the dashboard', (tester) async {
    await _pumpDashboardWithCache(
      tester,
      DateTime.now().subtract(const Duration(hours: 7)),
    );
    expect(find.text('البيانات قديمة - يرجى التحديث'), findsOneWidget);
    expect(find.text('23°'), findsNothing);
  });

  testWidgets('accepts a two-hour-old weather cache in the dashboard', (tester) async {
    await _pumpDashboardWithCache(
      tester,
      DateTime.now().subtract(const Duration(hours: 2)),
    );
    expect(find.text('23°'), findsOneWidget);
    expect(find.text('البيانات قديمة - يرجى التحديث'), findsNothing);
  });

  testWidgets('rejects a future-dated weather cache in the dashboard', (tester) async {
    await _pumpDashboardWithCache(
      tester,
      DateTime.now().add(const Duration(minutes: 10)),
    );
    expect(find.text('البيانات قديمة - يرجى التحديث'), findsOneWidget);
    expect(find.text('23°'), findsNothing);
  });
}
