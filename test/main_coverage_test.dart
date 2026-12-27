import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart';
import 'package:sirsir_travel_morocco/models/stadium.dart';
import 'package:sirsir_travel_morocco/services/favorites_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appLanguage.value = 'ar';
  });

  test('translation and city labels cover supported, fallback and unknown values', () {
    expect(tr('اكتشف المغرب معنا'), 'اكتشف المغرب معنا');
    expect(cityLabel('طنجة'), 'طنجة');

    appLanguage.value = 'en';
    expect(tr('اكتشف المغرب معنا'), 'Discover Morocco with us');
    expect(cityLabel('طنجة'), 'Tangier');

    appLanguage.value = 'fr';
    expect(cityLabel('طنجة'), 'Tanger');
    appLanguage.value = 'es';
    expect(cityLabel('طنجة'), 'Tánger');
    expect(cityLabel('مدينة غير معروفة'), 'مدينة غير معروفة');

    appLanguage.value = 'de';
    expect(tr('اكتشف المغرب معنا'), 'اكتشف المغرب معنا');
    expect(cityLabel('طنجة'), 'طنجة');
  });

  testWidgets('language changes persist and update the application direction', (tester) async {
    await tester.pumpWidget(const SirSirApp(useMockData: true, showTravelDashboard: false));
    expect(find.text('SIIR SIIR TRAVEL MOROCCO'), findsOneWidget);
    expect(find.byType(Directionality), findsWidgets);

    await changeAppLanguage('en');
    await tester.pumpAndSettle();
    expect(appLanguage.value, 'en');
    expect(find.text('Discover Morocco with us'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('app_language'), 'en');
  });

  testWidgets('Firebase unavailable screen explains guest access', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FirebaseUnavailableScreen()));
    expect(find.textContaining('خدمة الحسابات غير متاحة حالياً'), findsOneWidget);
    expect(find.textContaining('كضيف'), findsOneWidget);
  });

  testWidgets('bookings screen lists only official transport portals', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BookingsScreen()));
    expect(find.text('ONCF'), findsOneWidget);
    expect(find.text('CTM'), findsOneWidget);
    expect(find.text('RAM'), findsOneWidget);
    expect(find.text('ADM'), findsOneWidget);
    expect(find.textContaining('الموقع الرسمي للشركة'), findsOneWidget);
  });

  testWidgets('stadium directory opens a detail page with independently labelled statuses', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StadiumScreen()));
    expect(find.text('رادار ملاعب المغرب'), findsOneWidget);
    expect(find.text('الملعب الكبير لطنجة'), findsOneWidget);

    await tester.tap(find.text('الملعب الكبير لطنجة'));
    await tester.pumpAndSettle();
    expect(find.text('معلومات الملعب'), findsOneWidget);
    expect(find.textContaining('الحالة التشغيلية'), findsOneWidget);
    expect(find.textContaining('حالة الترشيح'), findsOneWidget);
  });

  testWidgets('stadium details cover optional target capacity, verification date and source omission', (tester) async {
    const stadium = Stadium(
      name: 'ملعب اختبار',
      city: 'طنجة',
      capacity: 'قيد التحقق',
      description: 'بيانات اختبارية محلية.',
      status: 'candidate',
      operationalStatus: 'verification_pending',
      targetCapacity: 45000,
      lastVerified: null,
      sourceUrl: null,
    );
    await tester.pumpWidget(MaterialApp(home: StadiumDetailsScreen(stadium: stadium)));
    expect(find.text('ملعب اختبار'), findsOneWidget);
    expect(find.textContaining('السعة المستهدفة'), findsOneWidget);
    expect(find.textContaining('لم يتم التحقق بعد'), findsOneWidget);
    expect(find.textContaining('المصدر الرسمي'), findsNothing);
  });

  testWidgets('image credits screen renders the real bundled attribution register', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ImageCreditsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('حقوق الصور ومصادرها'), findsOneWidget);
    expect(find.text('stadium_moulay_abdellah_rabat.jpg'), findsOneWidget);
    expect(find.text('stadium_adrar_agadir.jpg'), findsOneWidget);
    expect(find.text('stadium_fes.jpg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorites screen handles the empty state and removes a saved place', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FavoritesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد أماكن مفضلة بعد'), findsOneWidget);

    await FavoritesService.toggleFavorite('المدينة العتيقة');
    await tester.pumpWidget(const MaterialApp(home: FavoritesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('المدينة العتيقة'), findsOneWidget);

    await tester.tap(find.byTooltip('إزالة من المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد أماكن مفضلة بعد'), findsOneWidget);
    expect(await FavoritesService.getFavorites(), isEmpty);
  });

  testWidgets('home shortcuts open favorites and official booking pages', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: HomeScreen(useMockData: true, showTravelDashboard: false),
    ));
    await tester.tap(find.byTooltip('المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد أماكن مفضلة بعد'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('حجوزاتي'));
    await tester.pumpAndSettle();
    expect(find.text('ONCF'), findsOneWidget);
  });

  testWidgets('discovery lets visitors save a place and open its city guide', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DiscoverScreen()));
    await tester.pumpAndSettle();

    final favoriteButtons = find.byTooltip('المفضلة');
    expect(favoriteButtons, findsWidgets);
    await tester.tap(favoriteButtons.at(1));
    await tester.pumpAndSettle();
    expect(await FavoritesService.isFavorite('المدينة العتيقة'), isTrue);

    await tester.tap(find.text('المدينة العتيقة').first);
    await tester.pumpAndSettle();
    expect(find.text('المدينة العتيقة'), findsWidgets);
    expect(find.text('تطوان'), findsWidgets);
  });


  testWidgets('home account shortcut falls back to guest information when Firebase is unavailable', (tester) async {
    firebaseReady = false;
    await tester.pumpWidget(const MaterialApp(
      home: HomeScreen(useMockData: true, showTravelDashboard: false),
    ));
    await tester.tap(find.byTooltip('حساب SirSir'));
    await tester.pumpAndSettle();
    expect(find.textContaining('خدمة الحسابات غير متاحة حالياً'), findsOneWidget);
  });

  testWidgets('home language menu switches to English through the visible control', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: HomeScreen(useMockData: true, showTravelDashboard: false),
    ));
    await tester.tap(find.byTooltip('اللغة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(appLanguage.value, 'en');
    expect(find.text('Discover Morocco with us'), findsOneWidget);
  });

}
