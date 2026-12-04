import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/widgets/north_morocco_hero.dart';

void main() {
  testWidgets('northern Morocco hero and destination gallery render in Arabic',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  NorthMoroccoHero(),
                  NorthernDestinationsStrip(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('حيث يلتقي البحر بالغابة'), findsOneWidget);
    expect(find.text('وجهات من الشمال'), findsOneWidget);
    expect(find.text('وادي لاو'), findsOneWidget);
    expect(find.text('الحسيمة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('northern Morocco hero localizes for French', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        home: Scaffold(body: NorthMoroccoHero()),
      ),
    );

    await tester.pump();

    expect(find.text('Là où la mer rencontre la forêt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
