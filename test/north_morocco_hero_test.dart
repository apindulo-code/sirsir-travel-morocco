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
      _testApp(
        const Locale('ar'),
        const Column(
          children: [
            NorthMoroccoHero(),
            NorthernDestinationsStrip(),
          ],
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    final firstImage = tester.widget<Image>(find.byType(Image).first);
    expect(firstImage.image, isA<AssetImage>());
    expect((firstImage.image as AssetImage).assetName,
        'assets/images/destinations/chefchaouen.webp');
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is NetworkImage,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('hero painter handles normal and zero sizes without network images',
      (tester) async {
    await tester.pumpWidget(
      _testApp(const Locale('ar'), const NorthMoroccoHero()),
    );

    final heroPaint = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter != null,
      ).first,
    );
    final painter = heroPaint.painter;
    expect(painter, isNotNull);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomPaint(
          painter: painter,
          size: const Size(320, 180),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomPaint(
          painter: painter,
          size: Size.zero,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('northern Morocco hero localizes for English and Spanish', (tester) async {
    await tester.pumpWidget(
      _testApp(const Locale('en'), const NorthMoroccoHero()),
    );
    expect(find.text('Where the sea meets the forest'), findsOneWidget);

    await tester.pumpWidget(
      _testApp(const Locale('es'), const NorthMoroccoHero()),
    );
    expect(find.text('Donde el mar se encuentra con el bosque'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}
