import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;
import 'package:sirsir_travel_morocco/screens/route_planner_screen.dart' as route_planner;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'SirSir home, visitor discovery and 2030 fan hub work as one journey',
    (tester) async {
      await app.main();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump();

      expect(find.text('اكتشف المغرب معنا'), findsOneWidget);
      expect(find.text('ابحث عن رحلتك'), findsOneWidget);
      final homeList = find.byKey(const ValueKey('home_list'));
      expect(homeList, findsOneWidget);
      // The services section is below the travel dashboard and is built lazily.
      await tester.scrollUntilVisible(
        find.text('مركز المشجعين 2030'),
        420,
        scrollable: find.descendant(of: homeList, matching: find.byType(Scrollable)),
      );
      expect(find.text('مركز المشجعين 2030'), findsOneWidget);

      // Open the 2030 hub from the real SirSir home screen.
      await tester.tap(find.text('مركز المشجعين 2030'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);
      expect(find.text('ملعب ابن بطوطة'), findsOneWidget);

      // Verify the offline Darija phrasebook tab.
      await tester.tap(find.text('عبارات مفيدة'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.scrollUntilVisible(
        find.text('فين كاين الملعب؟'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('فين كاين الملعب؟'), findsOneWidget);

      // Verify the travel-tools tab and open the existing route planner.
      await tester.tap(find.text('التنقل'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('مخطط الطريق بين المدن'), findsOneWidget);

      await tester.tap(find.text('مخطط الطريق بين المدن'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('مخطط الطريق داخل المغرب'), findsOneWidget);

      // Return to the hub and then the home screen without making a network call.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(route_planner.RoutePlannerScreen), findsNothing);
      expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(route_planner.RoutePlannerScreen), findsNothing);
      expect(find.byType(app.HomeScreen), findsOneWidget);
      // The home list preserves its previous scroll offset when routes are popped.
      // Its earlier search-section assertion already verified the content; avoid
      // ensureVisible here because lazy list children above the viewport have no element.
      expect(homeList, findsOneWidget);
    },
  );
}
