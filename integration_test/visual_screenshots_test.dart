import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;
import 'package:sirsir_travel_morocco/data/tourist_places_data.dart';
import 'package:sirsir_travel_morocco/theme/sirsir_theme.dart';
import 'package:sirsir_travel_morocco/screens/fan_2030_hub_screen.dart';
import 'package:sirsir_travel_morocco/screens/hajj_umrah_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture deterministic guest, discovery, 2030 and Hajj screens',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.appLanguage.value = 'ar';
    app.firebaseReady = false;
    debugPrint('VISUAL: converting Flutter surface to image');
    await binding.convertFlutterSurfaceToImage();
    debugPrint('VISUAL: surface conversion completed');

    debugPrint('VISUAL: attaching guest app widget tree');
    await tester.pumpWidget(const app.SirSirApp(
      useMockData: true,
      showTravelDashboard: false,
    ));
    debugPrint('VISUAL: guest app pumpWidget returned');
    await tester.pump(const Duration(milliseconds: 900));
    debugPrint('VISUAL: initial guest frame completed');
    expect(find.byType(app.HomeScreen), findsOneWidget);
    expect(find.text('سير سير للسياحة في المغرب'), findsOneWidget);
    await binding.takeScreenshot('00-home-guest');

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: const app.DiscoverScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(app.DiscoverScreen), findsOneWidget);

    final destinationAssets = touristPlaces
        .map((place) => place.imageAsset)
        .whereType<String>()
        .toSet();
    // Keep this assertion tied to the current catalogue, not an obsolete
    // historical count. The dedicated asset-integrity suite checks each file.
    expect(destinationAssets.length, touristPlaces.length);
    expect(destinationAssets.length, greaterThanOrEqualTo(20));
    await binding.takeScreenshot('01-discover');

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: const Fan2030HubScreen(language: 'ar'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('02-fan-hub-2030');

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: SirSirTheme.light,
        home: const HajjUmrahScreen(language: 'ar'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('فضاء الحج والعمرة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await binding.takeScreenshot('03-hajj-umrah');
  });
}
