import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/main.dart';
import '../lib/screens/fan_2030_hub_screen.dart';

void main() {
  test('Arabic is the default application language', () {
    expect(appLanguage.value, 'ar');
    expect(tr('اكتشف المغرب معنا'), 'اكتشف المغرب معنا');
  });

  test('Moroccan city labels remain available in Arabic', () {
    expect(cityLabel('تطوان'), 'تطوان');
    expect(cityLabel('طنجة'), 'طنجة');
  });

  testWidgets('the home screen renders its first frame', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SirSirApp());
    expect(find.text('اكتشف المغرب معنا'), findsOneWidget);
    expect(find.text('ابحث عن رحلتك'), findsOneWidget);
  });


  testWidgets('the unified 2030 fan hub works across all four app languages and tabs', (tester) async {
    await tester.view.setPhysicalSize(const Size(1080, 1920));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'ar')),
    );
    expect(find.text('مركز المشجعين والزوار 2030'), findsOneWidget);
    expect(find.text('ملعب ابن بطوطة'), findsOneWidget);

    await tester.tap(find.text('عبارات مفيدة'));
    await tester.pumpAndSettle();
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
    expect(find.text('Where is the stadium?'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'fr')),
    );
    expect(find.text('Espace supporters et visiteurs 2030'), findsOneWidget);
    await tester.tap(find.text('Expressions utiles'));
    await tester.pumpAndSettle();
    expect(find.text('Où se trouve le stade ?'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Fan2030HubScreen(language: 'es')),
    );
    expect(find.text('Centro de aficionados y visitantes 2030'), findsOneWidget);
    await tester.tap(find.text('Frases útiles'));
    await tester.pumpAndSettle();
    expect(find.text('¿Dónde está el estadio?'), findsOneWidget);
  });
}
