import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  test('news ticker uses a readable 50-second cycle', () {
    expect(travelNewsTickerDuration, const Duration(seconds: 50));
  });

  testWidgets('marine card restores estimated fish activity and tide times', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      padding: EdgeInsets.all(12),
      child: TravelDashboard(language: 'ar', useMockData: true),
    ))));
    await tester.pump(const Duration(milliseconds: 100));
    final fish = find.textContaining('نشاط الأسماك');
    await tester.scrollUntilVisible(fish, 350, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('مؤشر نشاط متوسط (تقديري)'), findsOneWidget);
    expect(find.text('المدّ العالي'), findsOneWidget);
    expect(find.text('الجزر المنخفض'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}