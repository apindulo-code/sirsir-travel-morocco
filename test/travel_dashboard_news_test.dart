import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/services/travel_news_service.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

Map<String, dynamic> _travelPayload() {
  return {
    'weather': {
      'current': {
        'temperature_2m': 23,
        'relative_humidity_2m': 54,
        'precipitation': 0,
        'weather_code': 1,
        'wind_speed_10m': 12,
        'wind_direction_10m': 285,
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
  };
}

Future<void> _pumpNews(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: TickerMode(
          enabled: false,
          child: child,
        ),
      ),
    ),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('loads headlines through the injected source and reloads on language change',
      (tester) async {
    final requestedLanguages = <String>[];
    Future<List<TravelNewsItem>> newsLoader({required String language}) async {
      requestedLanguages.add(language);
      return [
        TravelNewsItem(
          title: language == 'fr' ? 'Actualité du Maroc' : 'Morocco travel headline',
          url: 'https://example.com/news',
          source: 'Test publisher',
        ),
      ];
    }

    Widget dashboard(String language) => TravelDashboard(
      language: language,
      useMockData: false,
      dataLoader: ({required latitude, required longitude, required city}) async =>
          _travelPayload(),
      newsLoader: newsLoader,
    );

    await _pumpNews(tester, dashboard('en'));
    expect(requestedLanguages, ['en']);
    expect(find.textContaining('Morocco travel headline'), findsOneWidget);

    await _pumpNews(tester, dashboard('fr'));
    expect(requestedLanguages, ['en', 'fr']);
    expect(find.textContaining('Actualité du Maroc'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a retryable news error when the news source fails',
      (tester) async {
    var attempts = 0;
    Future<List<TravelNewsItem>> newsLoader({required String language}) async {
      attempts++;
      throw StateError('offline fixture');
    }

    await _pumpNews(
      tester,
      TravelDashboard(
        language: 'en',
        useMockData: false,
        dataLoader: ({required latitude, required longitude, required city}) async =>
            _travelPayload(),
        newsLoader: newsLoader,
      ),
    );

    expect(attempts, 1);
    expect(
      find.text('Could not load news. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
