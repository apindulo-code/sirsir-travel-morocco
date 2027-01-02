import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/services/background_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('refreshes weather using the saved city and stores the success timestamp',
      () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    final client = MockClient((request) async {
      expect(request.url.host, 'api.open-meteo.com');
      expect(request.url.queryParameters['latitude'], '35.7595');
      expect(request.url.queryParameters['longitude'], '-5.834');
      expect(request.url.queryParameters['timezone'], 'auto');
      return http.Response(
        jsonEncode({
          'current': {
            'temperature_2m': 22.4,
            'wind_speed_10m': 11.6,
            'weather_code': 0,
          },
        }),
        200,
      );
    });
    addTearDown(client.close);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('travel_city', 'طنجة');
    await preferences.setString('app_language', 'en');

    expect(await BackgroundService.refreshWeather(client: client), isTrue);
    expect(
      preferences.getInt('sirsir_weather_background_last_success'),
      isNotNull,
    );
  });

  test('falls back to Casablanca for an unknown saved city', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    final client = MockClient((request) async {
      expect(request.url.queryParameters['latitude'], '33.5731');
      expect(request.url.queryParameters['longitude'], '-7.5898');
      return http.Response(
        jsonEncode({
          'current': {
            'temperature_2m': 19,
            'wind_speed_10m': 5,
            'weather_code': 2,
          },
        }),
        200,
      );
    });
    addTearDown(client.close);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('travel_city', 'Unknown City');

    expect(await BackgroundService.refreshWeather(client: client), isTrue);
  });

  test('uses valid saved coordinates instead of city defaults', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    final client = MockClient((request) async {
      expect(request.url.queryParameters['latitude'], '34.1');
      expect(request.url.queryParameters['longitude'], '-6.8');
      return http.Response(
        jsonEncode({
          'current': {
            'temperature_2m': 17,
            'wind_speed_10m': 7,
            'weather_code': 3,
          },
        }),
        200,
      );
    });
    addTearDown(client.close);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('travel_city', 'طنجة');
    await preferences.setDouble('travel_latitude', 34.1);
    await preferences.setDouble('travel_longitude', -6.8);

    expect(await BackgroundService.refreshWeather(client: client), isTrue);
  });

  test('returns false for HTTP failures, malformed JSON and incomplete data',
      () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    final serverFailure = MockClient(
      (_) async => http.Response('unavailable', 503),
    );
    addTearDown(serverFailure.close);
    expect(
      await BackgroundService.refreshWeather(client: serverFailure),
      isFalse,
    );

    final malformed = MockClient((_) async => http.Response('{bad json', 200));
    addTearDown(malformed.close);
    expect(
      await BackgroundService.refreshWeather(client: malformed),
      isFalse,
    );

    final incomplete = MockClient((_) async => http.Response(
          jsonEncode({'current': {'temperature_2m': 20}}),
          200,
        ));
    addTearDown(incomplete.close);
    expect(
      await BackgroundService.refreshWeather(client: incomplete),
      isFalse,
    );
  });

  test('returns false when the network client throws', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    final client = MockClient((_) async => throw Exception('offline'));
    addTearDown(client.close);

    expect(await BackgroundService.refreshWeather(client: client), isFalse);
  });

  test('accepts the non-networking iOS initialization guard', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    await expectLater(BackgroundService.initialize(), completes);
  });

  test('rejects non-numeric weather fields and invalid response shapes', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    final responses = <http.Response>[
      http.Response(jsonEncode({'current': 'not-an-object'}), 200),
      http.Response(jsonEncode({'current': {'temperature_2m': 'warm', 'wind_speed_10m': 4}}), 200),
      http.Response(jsonEncode({'current': {'temperature_2m': 20, 'wind_speed_10m': 4, 'weather_code': 'clear'}}), 200),
    ];
    for (final response in responses) {
      final client = MockClient((_) async => response);
      addTearDown(client.close);
      expect(await BackgroundService.refreshWeather(client: client), isFalse);
    }
  });

  test('uses the localized city path for French and Spanish refreshes', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);

    for (final language in ['fr', 'es', 'de']) {
      SharedPreferences.setMockInitialValues({
        'travel_city': 'طنجة',
        'app_language': language,
      });
      final client = MockClient((_) async => http.Response(
        jsonEncode({'current': {
          'temperature_2m': 21,
          'wind_speed_10m': 8,
          'weather_code': 1,
        }}),
        200,
      ));
      addTearDown(client.close);
      expect(await BackgroundService.refreshWeather(client: client), isTrue);
    }
  });
}
