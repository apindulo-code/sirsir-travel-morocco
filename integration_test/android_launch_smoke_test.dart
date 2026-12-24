import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android smoke: guest home renders without crashing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.appLanguage.value = 'ar';
    app.firebaseReady = false;

    await tester.pumpWidget(const app.SirSirApp(
      useMockData: true,
      showTravelDashboard: false,
    ));
    // Use bounded pumps instead of pumpAndSettle: production widgets may keep
    // scheduling frames for maps, location and animations.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('سير سير للسياحة في المغرب'), findsOneWidget);
    expect(find.byKey(const ValueKey('home_list')), findsOneWidget);
  });
}
