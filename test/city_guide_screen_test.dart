import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/main.dart';

void main() {
  setUp(() {
    appLanguage.value = 'ar';
  });

  testWidgets('Chefchaouen city guide lists its attractions and transport searches', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CityGuideScreen(city: 'شفشاون')),
    );

    expect(find.text('قصبة شفشاون'), findsOneWidget);
    expect(find.text('رأس الماء'), findsOneWidget);
    expect(find.text('محطات القطار'), findsOneWidget);
    expect(find.text('المطارات'), findsOneWidget);
    expect(find.text('محطات الحافلات'), findsOneWidget);
    expect(find.text('مواقف سيارات الأجرة'), findsOneWidget);
    expect(find.text('الطرق السيارة ومداخلها'), findsOneWidget);
    expect(find.text('الموانئ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('city guide handles a pending local photo asset safely', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CityGuideScreen(city: 'مرزوكة')),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرزوكة وبوابة عرق الشبي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('city guide transport labels follow the selected language', (tester) async {
    appLanguage.value = 'en';
    await tester.pumpWidget(
      const MaterialApp(home: CityGuideScreen(city: 'شفشاون')),
    );

    expect(find.text('Train stations'), findsOneWidget);
    expect(find.text('Airports'), findsOneWidget);
    expect(find.text('Bus stations'), findsOneWidget);
    expect(find.text('Taxi ranks'), findsOneWidget);
    expect(find.text('Motorways & access points'), findsOneWidget);
    expect(find.text('Ports'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
