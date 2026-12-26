import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final start = DateTime(2026, 12, 17);

  Map<String, dynamic> hourlyWeather() => {
        'time': List.generate(
          48,
          (i) => start.add(Duration(hours: i)).toIso8601String().substring(0, 16),
        ),
        'temperature_2m': List.generate(48, (i) => 20 + i),
        'relative_humidity_2m': List.generate(48, (i) => 40 + i),
        'pressure_msl': List.generate(48, (i) => 1000 + i),
        'wind_speed_10m': List.generate(48, (i) => 5 + i),
        'wind_direction_10m': List.generate(48, (i) => (i * 45) % 360),
      };

  Map<String, dynamic> hourlyMarine({bool missingAtHourSeven = false}) {
    final times = List.generate(
      48,
      (i) => start.add(Duration(hours: i)).toIso8601String().substring(0, 16),
    );
    final waveHeights = List<dynamic>.generate(48, (i) => 0.5 + i * 0.1);
    if (missingAtHourSeven) waveHeights[7] = null;
    return {
      'time': times,
      'wave_height': waveHeights,
      'wave_direction': List.generate(48, (i) => (i * 45) % 360),
      'wave_period': List.generate(48, (i) => 6 + i.toDouble()),
      'sea_level_height_msl': List.generate(48, (i) => i / 100),
    };
  }

  Future<Map<String, dynamic>> payload({bool marine = true}) async => {
        'weather': {
          'current': {
            'temperature_2m': 20,
            'relative_humidity_2m': 40,
            'precipitation': 0,
            'weather_code': 0,
            'wind_speed_10m': 5,
            'wind_direction_10m': 0,
            'pressure_msl': 1000,
          },
          'hourly': hourlyWeather(),
          'daily': {
            'time': List.generate(
              5,
              (i) => start.add(Duration(days: i)).toIso8601String().substring(0, 10),
            ),
            'weather_code': [0, 0, 0, 0, 0],
            'temperature_2m_min': [10, 10, 10, 10, 10],
            'temperature_2m_max': [25, 25, 25, 25, 25],
            'precipitation_probability_max': [0, 0, 0, 0, 0],
            'wind_speed_10m_max': [10, 10, 10, 10, 10],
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
        'sea': marine
            ? {
                'hourly': hourlyMarine(missingAtHourSeven: true),
                'current': {'wave_height': 0.5, 'wave_period': 6, 'wave_direction': 0},
                'daily': {'wave_height_max': [1, 1, 1]},
              }
            : null,
      };

  testWidgets('slider selects the exact hourly marine and weather observations', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TravelDashboard(
            language: 'ar',
            initialCity: 'الدار البيضاء',
            dataLoader: ({required latitude, required longitude, required city}) => payload(),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final sliderFinder = find.byKey(const ValueKey('marine-hour-slider'));
    await tester.ensureVisible(sliderFinder);
    var slider = tester.widget<Slider>(sliderFinder);
    expect(slider.max, 47);

    const expectedWaveHeights = <int, String>{
      0: '0.5 m',
      6: '1.1 m',
      12: '1.7 m',
      18: '2.3 m',
    };
    for (final entry in expectedWaveHeights.entries) {
      slider = tester.widget<Slider>(sliderFinder);
      slider.onChanged!(entry.key.toDouble());
      await tester.pump();
      expect(find.text(entry.value), findsOneWidget);
      expect(find.text('${20 + entry.key} °C'), findsOneWidget);
    }
    expect(find.text('1006 hPa'), findsNothing);

    slider = tester.widget<Slider>(sliderFinder);
    slider.onChanged!(7);
    await tester.pump();

    expect(find.text('غير متاح'), findsAtLeastNWidgets(1));
    expect(find.text('1.1 m'), findsNothing);
    expect(find.text('27 °C'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('weather timeline remains usable when marine API data is unavailable', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TravelDashboard(
            language: 'ar',
            initialCity: 'الداخلة',
            dataLoader: ({required latitude, required longitude, required city}) => payload(marine: false),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final sliderFinder = find.byKey(const ValueKey('marine-hour-slider'));
    await tester.ensureVisible(sliderFinder);
    expect(find.text('تعذر تحميل بيانات البحر. أعد المحاولة.'), findsOneWidget);

    final slider = tester.widget<Slider>(sliderFinder);
    slider.onChanged!(12);
    await tester.pump();

    expect(find.text('32 °C'), findsOneWidget);
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    expect(find.byKey(const ValueKey('marine-unavailable-message')), findsOneWidget);
    expect(find.text('تعذر تحميل بيانات البحر. أعد المحاولة.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
