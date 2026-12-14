import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;
import 'package:sirsir_travel_morocco/data/tourist_places_data.dart';
import 'package:sirsir_travel_morocco/theme/sirsir_theme.dart';
import 'package:sirsir_travel_morocco/screens/fan_2030_hub_screen.dart';
import 'package:sirsir_travel_morocco/screens/hajj_umrah_screen.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart' as dashboard;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();


  testWidgets('capture home, city guide, weather and prayer screens', (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.appLanguage.value = 'ar';
    await binding.convertFlutterSurfaceToImage();

    Widget localizedApp(Widget home, String language) => MaterialApp(
      locale: Locale(language),
      theme: SirSirTheme.light,
      builder: (context, child) => Directionality(
        textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: home,
    );

    await tester.pumpWidget(localizedApp(const app.HomeScreen(useMockData: true), 'ar'));
    // Home contains an intentionally repeating dashboard animation; use
    // bounded frame pumping rather than pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 900));
    await binding.takeScreenshot('00-home');

    await tester.pumpWidget(
      localizedApp(const app.CityGuideScreen(city: 'طنجة'), 'ar'),
    );
    await tester.pumpAndSettle();
    expect(find.text('المعالم السياحية'), findsOneWidget);
    await binding.takeScreenshot('05-city-guide');

    await tester.pumpWidget(
      localizedApp(
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: dashboard.TravelDashboard(language: 'ar', useMockData: true),
          ),
        ),
        'ar',
      ),
    );
    // Weather/prayer requests are network-backed; capture the deterministic
    // loading/current layout without waiting indefinitely for network streams.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('الطقس الآن'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('07-weather');

    final forecastHeading = find.text('توقعات خمسة أيام');
    await tester.ensureVisible(forecastHeading);
    await tester.pump(const Duration(milliseconds: 250));
    await binding.takeScreenshot('07-five-day-forecast');
    final fishHeading = find.textContaining('نشاط الأسماك');
    await tester.ensureVisible(fishHeading);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('المدّ العالي'), findsOneWidget);
    expect(find.textContaining('الجزر المنخفض'), findsOneWidget);
    await binding.takeScreenshot('07-marine-fish-activity-tides');

    final prayerHeading = find.text('مواقيت الصلاة');
    // Wait for live weather/prayer providers, with a bounded timeout.
    for (var attempt = 0; attempt < 20 && prayerHeading.evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(prayerHeading, findsOneWidget);
    await tester.ensureVisible(prayerHeading);
    await tester.pump(const Duration(milliseconds: 400));
    await binding.takeScreenshot('08-prayer');

    // Verify the app's four supported direction conventions explicitly.
    for (final language in ['ar', 'en', 'fr', 'es']) {
      app.appLanguage.value = language;
      await tester.pumpWidget(localizedApp(const app.DiscoverScreen(), language));
      await tester.pump(const Duration(milliseconds: 200));
      final context = tester.element(find.byType(app.DiscoverScreen));
      expect(
        Directionality.of(context),
        language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        reason: 'Unexpected text direction for locale $language',
      );
      expect(app.tr('اكتشف المغرب'), isNotEmpty);
    }
  });

  testWidgets('capture discovery destinations and booking screens', (tester) async {
    app.appLanguage.value = 'ar';
    SharedPreferences.setMockInitialValues({});
    await binding.convertFlutterSurfaceToImage();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: const app.DiscoverScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final discoverContext = tester.element(find.byType(app.DiscoverScreen));
    final destinationAssets = touristPlaces
        .map((place) => place.imageAsset)
        .whereType<String>()
        .toSet();
    expect(destinationAssets.length, 13);

    // Decode and precache every locally bundled destination photo before
    // capturing the emulator surface. This prevents a blank first-frame
    // screenshot while Flutter's asset image streams are still resolving.
    await tester.runAsync(() async {
      for (final assetPath in destinationAssets) {
        final data = await rootBundle.load(assetPath);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThan(0));
        expect(frame.image.height, greaterThan(0));
        frame.image.dispose();
        codec.dispose();
        await precacheImage(AssetImage(assetPath), discoverContext);
      }
    });
    await tester.pumpAndSettle();
    expect(find.byType(app.DiscoverScreen), findsOneWidget);
    final tetouanImage = find.byWidgetPredicate((widget) =>
      widget is Image && widget.image is AssetImage &&
      (widget.image as AssetImage).assetName ==
          'assets/images/destinations/tetouan.webp');
    expect(tetouanImage, findsOneWidget);
    expect(find.byWidgetPredicate((widget) =>
      widget is Image && widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.endsWith('.jpg')), findsWidgets);
    await tester.ensureVisible(tetouanImage);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('01-discover-top');

    final discoverList = find.byType(Scrollable).first;
    await tester.drag(discoverList, const Offset(0, -620));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('02-discover-middle');

    // Capture the six central/southern destination photos explicitly instead
    // of relying on a fixed scroll distance that can stop before their cards.
    final aitBenhaddouImage = find.byWidgetPredicate((widget) =>
      widget is Image && widget.image is AssetImage &&
      (widget.image as AssetImage).assetName ==
          'assets/images/destinations/ait_benhaddou.jpg');
    expect(aitBenhaddouImage, findsOneWidget);
    await tester.scrollUntilVisible(
      aitBenhaddouImage,
      500,
      scrollable: discoverList,
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('03-discover-southern-photos-top');

    await tester.scrollUntilVisible(
      find.text('خليج الداخلة'),
      500,
      scrollable: discoverList,
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('04-discover-southern-photos-bottom');

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: app.BookingScreen(
          trip: const app.Trip(
            company: 'CTM',
            origin: 'طنجة',
            destination: 'الدار البيضاء',
            departure: '08:30',
            arrival: '13:30',
            price: 140,
            type: 'حافلة عادية',
          ),
          travelDate: DateTime(2026, 12, 15),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('بيانات المسافر'), findsOneWidget);
    expect(find.text('الاسم الكامل'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('05-booking-screen');
  });

  testWidgets('capture offline 2030 hub and Hajj guidance screens', (tester) async {
    await binding.convertFlutterSurfaceToImage();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: const Fan2030HubScreen(language: 'ar'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('09-fan-hub-2030');

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: const HajjUmrahScreen(language: 'ar'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('فضاء الحج والعمرة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('10-hajj-umrah');
  });
}
