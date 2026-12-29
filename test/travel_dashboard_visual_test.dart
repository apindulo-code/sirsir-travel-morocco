import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;

void main() {
  test('hero title retains the four required localized brand strings', () {
    app.appLanguage.value = 'ar';
    expect(app.tr('سير سير للسياحة في المغرب'), 'سير سير للسياحة في المغرب');
    app.appLanguage.value = 'en';
    expect(app.tr('سير سير للسياحة في المغرب'), 'SirSir Travel Morocco');
    app.appLanguage.value = 'fr';
    expect(app.tr('سير سير للسياحة في المغرب'), 'SirSir Voyage Maroc');
    app.appLanguage.value = 'es';
    expect(app.tr('سير سير للسياحة في المغرب'), 'SirSir Viajes Marruecos');
    app.appLanguage.value = 'ar';
  });
  test('news ticker uses a readable 50-second cycle', () {
    expect(travelNewsTickerDuration, const Duration(seconds: 50));
  });

  testWidgets('news ticker keeps its complete headline without ellipsis', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: TravelDashboard(language: 'ar', useMockData: true, animateTickerInMock: true),
    ))));
    await tester.pump(const Duration(milliseconds: 100));
    final tickerFinder = find.textContaining('تنبيهات السفر');
    expect(tickerFinder, findsOneWidget);
    final ticker = tester.widget<Text>(tickerFinder);
    expect(ticker.data, contains('تابع تحذيرات البحر المحلية'));
    expect(ticker.maxLines, 1);
    expect(ticker.softWrap, isFalse);
    expect(ticker.overflow, TextOverflow.visible);
    expect(find.textContaining('لا يوجد اتصال حالياً'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marine card shows estimated fish activity and forecast sea-level extremes', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      padding: EdgeInsets.all(12),
      child: TravelDashboard(language: 'ar', useMockData: true),
    ))));
    await tester.pump(const Duration(milliseconds: 100));
    final fish = find.textContaining('مؤشر نشاط متوسط (تقديري)');
    await tester.scrollUntilVisible(fish, 350, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('مؤشر نشاط متوسط (تقديري)'), findsOneWidget);
    expect(find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is SeaStateGaugePainter), findsOneWidget);
    expect(find.byIcon(Icons.navigation_rounded), findsOneWidget);
    expect(find.text('أعلى مستوى متوقع'), findsOneWidget);
    expect(find.text('أدنى مستوى متوقع'), findsOneWidget);
    expect(find.textContaining('مؤشر تقديري'), findsOneWidget);
    expect(
      find.textContaining('المؤشر مبني على مستوى البحر المتوقع فقط'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  test('news ticker travels in the requested direction for each locale', () {
    expect(
      travelNewsTickerHorizontalOffset(isArabic: true, progress: 0, textWidth: 120, screenWidth: 360),
      -120,
    );
    expect(
      travelNewsTickerHorizontalOffset(isArabic: true, progress: 1, textWidth: 120, screenWidth: 360),
      360,
    );
    expect(
      travelNewsTickerHorizontalOffset(isArabic: false, progress: 0, textWidth: 120, screenWidth: 360),
      360,
    );
    expect(
      travelNewsTickerHorizontalOffset(isArabic: false, progress: 1, textWidth: 120, screenWidth: 360),
      -120,
    );
  });

}
  test('prayer cache rejects previous-day and future timestamps and expires at six hours', () {
    final now = DateTime(2026, 12, 29, 17);
    expect(
      isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 29, 12), now),
      isTrue,
    );
    expect(
      isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 29, 11), now),
      isFalse,
    );
    expect(
      isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 29, 17, 1), now),
      isFalse,
    );
    expect(
      isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 28, 23, 59), now),
      isFalse,
    );
  });

  test('sea gauge repaints only when its progress changes', () {
    const original = SeaStateGaugePainter(progress: 0.25);
    expect(
      original.shouldRepaint(const SeaStateGaugePainter(progress: 0.25)),
      isFalse,
    );
    expect(
      original.shouldRepaint(const SeaStateGaugePainter(progress: 0.75)),
      isTrue,
    );
  });

  test('prayer cache rejects previous-day and future timestamps and expires at six hours', () {
    final now = DateTime(2026, 12, 29, 17);
    expect(isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 29, 12), now), isTrue);
    expect(isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 29, 11), now), isFalse);
    expect(isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 29, 17, 1), now), isFalse);
    expect(isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 28, 23, 59), now), isFalse);
  });

  test('sea gauge repaints only when its progress changes', () {
    const original = SeaStateGaugePainter(progress: 0.25);
    expect(original.shouldRepaint(const SeaStateGaugePainter(progress: 0.25)), isFalse);
    expect(original.shouldRepaint(const SeaStateGaugePainter(progress: 0.75)), isTrue);
  });

}
