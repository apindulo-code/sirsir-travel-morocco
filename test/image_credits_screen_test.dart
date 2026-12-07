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
    expect(find.text('CC BY 2.0'), findsOneWidget);
    expect(find.text('CC0 1.0'), findsOneWidget);
    expect(find.text('Pending download'), findsNWidgets(6));
    expect(tester.takeException(), isNull);
  });
}
