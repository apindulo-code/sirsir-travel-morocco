import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;
import 'package:sirsir_travel_morocco/theme/sirsir_theme.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture discovery destinations and booking screens', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await binding.convertFlutterSurfaceToImage();

    await tester.pumpWidget(const MaterialApp(locale: const Locale('ar'), theme: SirSirTheme.light, home: app.DiscoverScreen()));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.byType(app.DiscoverScreen), findsOneWidget);
    expect(find.byWidgetPredicate((widget) =>
      widget is Image && widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.endsWith('.jpg')), findsWidgets);
    await binding.takeScreenshot('01-discover-six-destinations');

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
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('بيانات المسافر'), findsOneWidget);
    expect(find.text('الاسم الكامل'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    await binding.takeScreenshot('02-booking-screen');
  });
}
