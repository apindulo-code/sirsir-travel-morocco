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
    expect(find.text('ait-benhaddou.webp'), findsOneWidget);
    expect(find.text('erg-chebbi.webp'), findsOneWidget);
    expect(find.text('bab_boujloud.jpg'), findsOneWidget);
    expect(find.text('cap_spartel.jpg'), findsOneWidget);
    expect(find.text('kasbah_agadir.jpg'), findsOneWidget);
    expect(find.text('merzouga.jpg'), findsOneWidget);
    expect(find.textContaining('CC BY 2.0'), findsOneWidget);
    expect(find.textContaining('CC0 1.0'), findsOneWidget);
    expect(find.byTooltip('Source'), findsNWidgets(22));
    expect(tester.takeException(), isNull);
  });
}
