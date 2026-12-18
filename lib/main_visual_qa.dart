import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'main.dart' as app;
import 'travel_dashboard.dart' as dashboard;
import 'widgets/v2_home_sections.dart';
import 'screens/fan_2030_hub_screen.dart';
import 'screens/photo_library_screen.dart';
import 'theme/sirsir_theme.dart';

/// Deterministic web-only entrypoint used by Playwright visual QA.
/// It opens the real production widgets with network-backed services disabled.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final language = Uri.base.queryParameters['lang'] ?? 'ar';
  final requestedCity = Uri.base.queryParameters['city'];
  final requestedHour = int.tryParse(Uri.base.queryParameters['hour'] ?? '');
  app.appLanguage.value = language;
  app.firebaseReady = false;

  final screen = Uri.base.queryParameters['screen'] ?? 'discover';
  final Widget home = switch (screen) {
    'home' => app.HomeScreen(useMockData: true),
    'weather' => Scaffold(body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: dashboard.TravelDashboard(language: language, useMockData: true, animateTickerInMock: true, initialCity: requestedCity, initialHourIndex: requestedHour)))),
    'transport' => Scaffold(body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: V2TransportPanorama(onBookings: () {}, onRoute: () {})))),
    'booking' => const app.BookingsScreen(),
    'discover' => const app.DiscoverScreen(),
    'fan2030' => Fan2030HubScreen(language: language),
    'photo-library' => const PhotoLibraryScreen(),
    _ => const app.DiscoverScreen(),
  };

  runApp(
    MaterialApp(
      title: 'SirSir Travel Morocco — Visual QA',
      debugShowCheckedModeBanner: false,
      theme: SirSirTheme.light,
      locale: Locale(language),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
        Locale('fr'),
        Locale('es'),
      ],
      home: home,
    ),
  );
}
