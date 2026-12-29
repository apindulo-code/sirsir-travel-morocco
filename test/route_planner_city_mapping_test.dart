import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/route_planner_screen.dart';

void main() {
  const expected = <String, List<String>>{
    'ar': [
      'طنجة', 'تطوان', 'المضيق', 'مرتيل', 'الرباط', 'الدار البيضاء',
      'المحمدية', 'الجديدة', 'آسفي', 'الصويرة', 'أكادير', 'مراكش',
      'فاس', 'مكناس', 'وجدة', 'الناظور', 'الحسيمة', 'شفشاون',
      'العرائش', 'القنيطرة', 'بني ملال', 'خريبكة', 'ورزازات', 'العيون', 'الداخلة',
    ],
    'en': [
      'Tangier', 'Tetouan', 'Mdiq', 'Martil', 'Rabat', 'Casablanca',
      'Mohammedia', 'El Jadida', 'Safi', 'Essaouira', 'Agadir', 'Marrakech',
      'Fez', 'Meknes', 'Oujda', 'Nador', 'Al Hoceima', 'Chefchaouen',
      'Larache', 'Kenitra', 'Beni Mellal', 'Khouribga', 'Ouarzazate', 'Laayoune', 'Dakhla',
    ],
    'fr': [
      'Tanger', 'Tétouan', 'M’diq', 'Martil', 'Rabat', 'Casablanca',
      'Mohammedia', 'El Jadida', 'Safi', 'Essaouira', 'Agadir', 'Marrakech',
      'Fès', 'Meknès', 'Oujda', 'Nador', 'Al Hoceïma', 'Chefchaouen',
      'Larache', 'Kénitra', 'Béni Mellal', 'Khouribga', 'Ouarzazate', 'Laâyoune', 'Dakhla',
    ],
    'es': [
      'Tánger', 'Tetuán', 'Mdiq', 'Martil', 'Rabat', 'Casablanca',
      'Mohammedia', 'El Jadida', 'Safi', 'Essaouira', 'Agadir', 'Marrakech',
      'Fez', 'Mequinez', 'Uchda', 'Nador', 'Alhucemas', 'Chauen',
      'Larache', 'Kenitra', 'Beni Mellal', 'Khouribga', 'Ouarzazate', 'El Aaiún', 'Dajla',
    ],
  };

  for (final locale in expected.entries) {
    testWidgets('all 25 route city labels resolve in ${locale.key}', (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        home: RoutePlannerScreen(language: locale.key),
      ));
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pump(const Duration(milliseconds: 200));

      for (final city in locale.value) {
        expect(find.text(city), findsOneWidget,
            reason: 'Missing ${locale.key} route city label: $city');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
