import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart';
import 'package:sirsir_travel_morocco/models/stadium.dart';
import 'package:sirsir_travel_morocco/services/favorites_service.dart';
import 'package:sirsir_travel_morocco/screens/fan_2030_hub_screen.dart';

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
    await tester.pump(const Duration(milliseconds: 100));
    expect(appLanguage.value, 'en');
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('app_language'), 'en');
  });

  test('language selection remains active when preference storage fails', () async {
    await changeAppLanguage(
      'fr',
      preferencesLoader: () async => throw StateError('simulated storage failure'),
    );
    expect(appLanguage.value, 'fr');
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
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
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
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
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
    expect(find.text('المفضلة'), findsOneWidget);

    await FavoritesService.toggleFavorite('قصر آيت بن حدو');
    await tester.pumpWidget(const MaterialApp(
      key: ValueKey('favorites-populated'),
      home: FavoritesScreen(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('قصر آيت بن حدو'), findsOneWidget);

    await tester.tap(find.byTooltip('إزالة من المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد أماكن مفضلة بعد'), findsOneWidget);
    expect(await FavoritesService.getFavorites(), isEmpty);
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

  testWidgets('fan hub covers stadium, offline phrasebook and travel tools tabs', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: Fan2030HubScreen(language: 'en'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Fan & Visitor Hub 2030'), findsOneWidget);
    expect(find.text('Tangier Grand Stadium'), findsOneWidget);
    expect(find.text('Grand Stade Hassan II'), findsOneWidget);

    await tester.tap(find.text('Useful phrases'));
    await tester.pumpAndSettle();
    expect(find.text('Hello / Peace be upon you'), findsOneWidget);
    expect(find.text('Where is the stadium?'), findsOneWidget);

    await tester.tap(find.text('Getting around'));
    await tester.pumpAndSettle();
    expect(find.text('Intercity route planner'), findsOneWidget);
    expect(find.textContaining('confirm train and bus times'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fan hub translates its phrasebook and stadium directory in French and Spanish', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final locale in <({String code, String title, String tab, String phrase})>[
      (code: 'fr', title: 'Espace supporters et visiteurs 2030', tab: 'Expressions utiles', phrase: 'Où se trouve le stade ?'),
      (code: 'es', title: 'Centro de aficionados y visitantes 2030', tab: 'Frases útiles', phrase: '¿Dónde está el estadio?'),
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: Fan2030HubScreen(language: locale.code),
      ));
      await tester.pumpAndSettle();

      expect(find.text(locale.title), findsOneWidget);
      await tester.tap(find.text(locale.tab));
      await tester.pumpAndSettle();
      expect(find.text(locale.phrase), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('fan hub opens stadium detail and returns to the directory', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: Fan2030HubScreen(language: 'en'),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('stadium-name-الملعب الكبير لطنجة')));
    await tester.pumpAndSettle();

    expect(find.text('Tangier Grand Stadium'), findsNWidgets(2));
    expect(find.textContaining('Operational status'), findsOneWidget);
    expect(find.textContaining('Programme status'), findsOneWidget);
    expect(find.textContaining('Capacity'), findsOneWidget);
    expect(find.textContaining('candidate upgrade projects'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Fan & Visitor Hub 2030'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('city guide renders a populated destination and its transport categories', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: CityGuideScreen(city: 'طنجة')));
    await tester.pumpAndSettle();

    expect(find.text('طنجة'), findsWidgets);
    expect(find.text('المعالم السياحية'), findsOneWidget);
    expect(find.text('مغارة هرقل'), findsOneWidget);
    expect(find.text('النقل والوصول'), findsOneWidget);
    expect(find.text('محطات القطار'), findsOneWidget);
    expect(find.text('المطارات'), findsOneWidget);
    expect(find.text('محطات الحافلات'), findsOneWidget);
    expect(find.text('مواقف سيارات الأجرة'), findsOneWidget);
    expect(find.text('الطرق السيارة ومداخلها'), findsOneWidget);
    expect(find.text('الموانئ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('city guide presents the explicit empty-attractions state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CityGuideScreen(city: 'مدينة اختبار غير مسجلة')));
    await tester.pumpAndSettle();

    expect(find.text('مدينة اختبار غير مسجلة'), findsWidgets);
    expect(find.text('لا توجد معالم مسجلة لهذه المدينة بعد.'), findsOneWidget);
    expect(find.text('النقل والوصول'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home toolbar routes favorites, bookings and guest account actions', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    firebaseReady = false;
    final observer = _CountingNavigatorObserver();
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [observer],
      home: const HomeScreen(useMockData: true, showTravelDashboard: false),
    ));

    Future<void> tapAndReturn(Finder target) async {
      final pushesBeforeTap = observer.pushCount;
      await tester.tap(target);
      await tester.pump(const Duration(milliseconds: 500));
      expect(observer.pushCount, pushesBeforeTap + 1);
      navigatorKey.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tapAndReturn(find.byTooltip('المفضلة'));
    await tapAndReturn(find.byTooltip('حجوزاتي'));
    await tapAndReturn(find.byTooltip('حساب SirSir'));
    expect(observer.pushCount, 4); // Initial Home route plus three shortcut routes.
    expect(tester.takeException(), isNull);
  });

  testWidgets('home toolbar exposes favorites and official bookings shortcuts', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: HomeScreen(useMockData: true, showTravelDashboard: false),
    ));

    // Destination rendering is covered independently by the dedicated FavoritesScreen
    // and BookingsScreen tests; this assertion isolates HomeScreen's toolbar contract.
    expect(find.byTooltip('المفضلة'), findsOneWidget);
    expect(find.byTooltip('حجوزاتي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });}

class _CountingNavigatorObserver extends NavigatorObserver {
  int pushCount = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushCount++;
    super.didPush(route, previousRoute);
  }
}
