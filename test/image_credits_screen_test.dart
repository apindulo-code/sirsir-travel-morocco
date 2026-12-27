import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/main.dart';

void main() {
  setUp(() {
    appLanguage.value = 'en';
  });

  testWidgets('image credits screen lists authors, licenses and source-backed assets', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ImageCreditsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('oued-laou.webp'), findsOneWidget);
    expect(find.text('ait_benhaddou.jpg'), findsOneWidget);
    expect(find.text('merzouga.jpg'), findsOneWidget);
    expect(find.text('bab_boujloud.jpg'), findsOneWidget);
    expect(find.text('cap_spartel.jpg'), findsOneWidget);
    expect(find.text('essaouira.jpg'), findsOneWidget);
    expect(find.text('volubilis.jpg'), findsOneWidget);
    expect(find.text('ouzoud.jpg'), findsOneWidget);
    expect(find.text('dakhla.jpg'), findsOneWidget);
    expect(find.text('kasbah_agadir.jpg'), findsOneWidget);
    expect(find.text('stadium_moulay_abdellah_rabat.jpg'), findsOneWidget);
    expect(find.text('stadium_adrar_agadir.jpg'), findsOneWidget);
    expect(find.text('stadium_fes.jpg'), findsOneWidget);
    expect(find.text('merzouga.jpg'), findsOneWidget);
    expect(find.textContaining('CC BY-SA 2.0'), findsOneWidget);
    expect(find.textContaining('CC BY-SA 4.0'), findsWidgets);
    expect(find.byTooltip('Source'), findsNWidgets(19));
    expect(tester.takeException(), isNull);
  });
}
