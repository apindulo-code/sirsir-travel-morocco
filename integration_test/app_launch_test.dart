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
      debugPrint('E2E: launch app');
      await app.main();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump();

      expect(find.text('اكتشف المغرب معنا'), findsOneWidget);
      expect(find.text('ابحث عن رحلتك'), findsOneWidget);
      final homeList = find.byKey(const ValueKey('home_list'));
      expect(homeList, findsOneWidget);

      debugPrint('E2E: locate 2030 hub on home');
      await tester.scrollUntilVisible(
        find.text('مركز المشجعين 2030'),
        420,
        scrollable: find.descendant(of: homeList, matching: find.byType(Scrollable)),
      );
      expect(find.text('مركز المشجعين 2030'), findsOneWidget);

      debugPrint('E2E: open 2030 hub');
      await tester.tap(find.text('مركز المشجعين 2030'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);
      expect(find.text('ملعب ابن بطوطة'), findsOneWidget);

      debugPrint('E2E: verify Darija phrasebook');
      await tester.tap(find.text('عبارات مفيدة'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.scrollUntilVisible(
        find.text('فين كاين الملعب؟'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('فين كاين الملعب؟'), findsOneWidget);

      debugPrint('E2E: open travel tools and route planner');
      await tester.tap(find.text('التنقل'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('مخطط الطريق بين المدن'), findsOneWidget);

      await tester.tap(find.text('مخطط الطريق بين المدن'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('مخطط الطريق داخل المغرب'), findsOneWidget);

      // Use bounded frame pumping instead of pumpAndSettle: map/location widgets
      // may schedule continuous frames, which can make pumpAndSettle hang forever.
      debugPrint('E2E: return from route planner to hub');
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      expect(find.byType(route_planner.RoutePlannerScreen), findsNothing);
      expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);

      debugPrint('E2E: return from hub to home');
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      expect(find.byType(route_planner.RoutePlannerScreen), findsNothing);
      expect(find.byType(app.HomeScreen), findsOneWidget);

      debugPrint('E2E: restore home list and verify search');
      await tester.drag(homeList, const Offset(0, 1000));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text('ابحث عن رحلتك'), findsOneWidget);
      debugPrint('E2E: journey passed');
    },
  );
}
