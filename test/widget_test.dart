import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart';
import 'package:sirsir_travel_morocco/screens/fan_2030_hub_screen.dart';
import 'package:sirsir_travel_morocco/widgets/image_credit_info_button.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  test('Arabic is the default application language', () {
    expect(appLanguage.value, 'ar');
    expect(tr('اكتشف المغرب معنا'), 'اكتشف المغرب معنا');
  });

  test('Moroccan city labels remain available in Arabic', () {
    expect(cityLabel('تطوان'), 'تطوان');
    expect(cityLabel('طنجة'), 'طنجة');
  });

  testWidgets('the V2 home screen renders its Moroccan brand header', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SirSirApp(useMockData: true));
    await tester.pumpAndSettle();
    expect(find.text('سير سير للسياحة في المغرب'), findsOneWidget);
    expect(find.text('SIIR SIIR TRAVEL MOROCCO'), findsOneWidget);
    expect(find.byKey(const ValueKey('home_list')), findsOneWidget);
  });


  testWidgets('discovery cards avoid overflow on narrow screens with enlarged text', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 900),
          textScaler: TextScaler.linear(2.0),
        ),
        child: const MaterialApp(home: DiscoverScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('المدينة العتيقة'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('المدينة العتيقة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the unified 2030 fan hub works across all four app languages and tabs', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'ar')),
    );
    expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);
    expect(find.text('ملعب الحسن الثاني الكبير'), findsOneWidget);

    await tester.tap(find.text('عبارات مفيدة'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('فين كاين الملعب؟'),
      250,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('فين كاين الملعب؟'), findsOneWidget);

    await tester.tap(find.text('التنقل'));
    await tester.pumpAndSettle();
    expect(find.text('مخطط الطريق بين المدن'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'en')),
    );
    expect(find.text('Fan & Visitor Hub 2030'), findsOneWidget);
    await tester.tap(find.text('Useful phrases'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Where is the stadium?'),
      250,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Where is the stadium?'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'fr')),
    );
    expect(find.text('Espace supporters et visiteurs 2030'), findsOneWidget);
    await tester.tap(find.text('Expressions utiles'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Où se trouve le stade ?'),
      250,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Où se trouve le stade ?'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'es')),
    );
    expect(find.text('Centro de aficionados y visitantes 2030'), findsOneWidget);
    await tester.tap(find.text('Frases útiles'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('¿Dónde está el estadio?'),
      250,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('¿Dónde está el estadio?'), findsOneWidget);
  });

  testWidgets('all six current stadium records have localized names in every supported language', (tester) async {
    const canonicalNames = [
      'ملعب الحسن الثاني الكبير',
      'ملعب الأمير مولاي عبد الله',
      'الملعب الكبير لمراكش',
      'الملعب الكبير لطنجة',
      'الملعب الكبير لأكادير',
      'المركب الرياضي بفاس',
    ];
    const expected = <String, List<String>>{
      'ar': [
        'ملعب الحسن الثاني الكبير',
        'ملعب الأمير مولاي عبد الله',
        'الملعب الكبير لمراكش',
        'الملعب الكبير لطنجة',
        'الملعب الكبير لأكادير',
        'المركب الرياضي بفاس',
      ],
      'en': [
        'Grand Stade Hassan II',
        'Prince Moulay Abdellah Stadium',
        'Marrakech Grand Stadium',
        'Tangier Grand Stadium',
        'Agadir Grand Stadium',
        'Fez Sports Complex',
      ],
      'fr': [
        'Grand Stade Hassan II',
        'Stade du Prince Moulay Abdellah',
        'Grand Stade de Marrakech',
        'Grand Stade de Tanger',
        'Grand Stade d’Agadir',
        'Complexe sportif de Fès',
      ],
      'es': [
        'Gran Estadio Hassan II',
        'Estadio Príncipe Moulay Abdellah',
        'Gran Estadio de Marrakech',
        'Gran Estadio de Tánger',
        'Gran Estadio de Agadir',
        'Complejo deportivo de Fez',
      ],
    };

    for (final entry in expected.entries) {
      await tester.pumpWidget(
        MaterialApp(home: Fan2030HubScreen(language: entry.key)),
      );
      await tester.pumpAndSettle();
      for (var index = 0; index < canonicalNames.length; index++) {
        final stadiumFinder = find.byKey(
          ValueKey('stadium-name-${canonicalNames[index]}'),
        );
        expect(
          find.byKey(const ValueKey('stadiums_scroll_view')),
          findsOneWidget,
        );
        await tester.ensureVisible(stadiumFinder);
        await tester.pumpAndSettle();
        expect(
          stadiumFinder,
          findsOneWidget,
          reason: 'Could not scroll to the stadium card in the current locale',
        );
        expect(
          find.text(entry.value[index]),
          findsOneWidget,
          reason: 'Missing ${entry.key} stadium label: ${entry.value[index]}',
        );
      }
    }
  });



  testWidgets('JPG destination photo credits open in a dialog instead of overlaying the image', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: ImageCreditInfoButton(
              assetPath: 'assets/images/destinations/ouzoud.jpg',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Antony Stanley'), findsOneWidget);
    expect(find.text('CC BY-SA 2.0'), findsOneWidget);
    expect(find.text('ouzoud.jpg'), findsOneWidget);
  });

  testWidgets('six licensed destination photos render in discovery and city guides', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const destinations = <String, String>{
      'آيت بن حدو': 'assets/images/destinations/ait_benhaddou.jpg',
      'الصويرة': 'assets/images/destinations/essaouira.jpg',
      'مرزوكة': 'assets/images/destinations/merzouga.jpg',
      'مولاي إدريس زرهون': 'assets/images/destinations/volubilis.jpg',
      'أزيلال': 'assets/images/destinations/ouzoud.jpg',
      'الداخلة': 'assets/images/destinations/dakhla.jpg',
    };
    bool hasAsset(String path) => find.byWidgetPredicate((widget) {
      return widget is Image && widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == path;
    }).evaluate().isNotEmpty;

    await tester.pumpWidget(const MaterialApp(home: DiscoverScreen()));
    await tester.pumpAndSettle();
    for (final path in destinations.values) {
      expect(hasAsset(path), isTrue, reason: 'Missing discovery image: $path');
    }

    for (final entry in destinations.entries) {
      await tester.pumpWidget(MaterialApp(home: CityGuideScreen(city: entry.key)));
      await tester.pumpAndSettle();
      expect(hasAsset(entry.value), isTrue,
          reason: 'City guide ${entry.key} did not render ${entry.value}');
    }
  });

  testWidgets('home no longer exposes the simulated trip search', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: HomeScreen(useMockData: true)));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('ابحث عن رحلتك'), findsNothing);
    expect(find.text('ابحث عن الرحلات'), findsNothing);
    expect(find.text('إنشاء حجز تجريبي'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking shortcut opens official provider portals only', (tester) async {
    appLanguage.value = 'ar';
    await tester.pumpWidget(const MaterialApp(home: BookingsScreen()));
    expect(find.text('الحجز يتم على الموقع الرسمي للشركة'), findsOneWidget);
    expect(find.text('ONCF'), findsOneWidget);
    expect(find.text('CTM'), findsOneWidget);
    expect(find.text('RAM'), findsOneWidget);
    expect(find.text('ADM'), findsOneWidget);
  });

  testWidgets('mock weather and prayer dashboard fits a narrow viewport without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 900),
          textScaler: TextScaler.linear(1.2),
        ),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TravelDashboard(language: 'ar', useMockData: true),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('الطقس الآن'), findsOneWidget);
    expect(find.text('توقعات خمسة أيام'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('مواقيت الصلاة'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('مواقيت الصلاة'), findsOneWidget);
    final exception = tester.takeException();
    if (exception != null) {
      debugPrint('═══ OVERFLOW EXCEPTION ═══');
      debugPrint(exception.toString());
      if (exception is FlutterError) {
        for (final diag in exception.diagnostics) {
          debugPrint('─── DIAG ───');
          debugPrint(diag.toStringDeep());
        }
      }
      debugPrint('═══ END ═══');
    }
    if (exception != null) {
      debugPrint('═══ FULL RENDER TREE ═══');
      debugDumpRenderTree();
      debugPrint('═══ END RENDER TREE ═══');
    }
    expect(exception, isNull);
  });

}
