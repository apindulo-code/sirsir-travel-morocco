import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/widgets/north_morocco_hero.dart';

const _supportedLocales = <Locale>[
  Locale('ar'),
  Locale('en'),
  Locale('fr'),
  Locale('es'),
];

Widget _testApp(Locale locale, Widget child) {
  return MaterialApp(
    locale: locale,
    supportedLocales: _supportedLocales,
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('northern Morocco hero and destination gallery render in Arabic',
      (tester) async {
    await tester.pumpWidget(
      _testApp(
        const Locale('ar'),
        const Column(
          children: [
            NorthMoroccoHero(),
            SizedBox(height: 16),
            NorthernDestinationsStrip(),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('حيث يلتقي البحر بالغابة'), findsOneWidget);
    expect(find.text('وجهات من الشمال'), findsOneWidget);
    expect(find.text('وادي لاو'), findsOneWidget);
    expect(find.text('الحسيمة'), findsOneWidget);
    expect(find.text('شفشاون'), findsOneWidget);
    expect(find.text('طنجة'), findsOneWidget);
    expect(find.text('تطوان'), findsOneWidget);
    expect(find.text('أصيلة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('northern Morocco hero localizes for French', (tester) async {
    await tester.pumpWidget(
      _testApp(const Locale('fr'), const NorthMoroccoHero()),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Là où la mer rencontre la forêt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('northern hero renders offline without NetworkImage', (tester) async {
    await tester.pumpWidget(
      _testApp(const Locale('ar'), const NorthMoroccoHero()),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.byType(Image), findsNWidgets(7));
    expect(tester.widget<Image>(find.byType(Image).first).image, isA<AssetImage>());
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is NetworkImage,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
