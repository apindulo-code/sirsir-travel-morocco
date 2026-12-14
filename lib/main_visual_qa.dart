import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'main.dart' as app;
import 'screens/fan_2030_hub_screen.dart';
import 'theme/sirsir_theme.dart';

/// Deterministic web-only entrypoint used by Playwright visual QA.
/// It opens the real production widgets with network-backed services disabled.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final language = Uri.base.queryParameters['lang'] ?? 'ar';
  app.appLanguage.value = language;
  app.firebaseReady = false;

  final screen = Uri.base.queryParameters['screen'] ?? 'discover';
  final Widget home = switch (screen) {
    'home' => app.HomeScreen(useMockData: true),
    'booking' => app.BookingScreen(
        trip: app.sampleTrips.first,
        travelDate: DateTime(2026, 12, 15),
      ),
    'discover' => const app.DiscoverScreen(),
    'fan2030' => Fan2030HubScreen(language: language),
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
