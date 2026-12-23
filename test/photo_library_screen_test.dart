import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/photo_library_screen.dart';

void main() {
  test('Ouzoud photo reuses the canonical destination asset', () {
    final ouzoud = photoLibraryItems.singleWhere((item) => item.title == 'Ouzoud');
    expect(ouzoud.assetPath, 'assets/images/destinations/ouzoud.jpg');
    expect(ouzoud.author, 'Antony Stanley');
    expect(ouzoud.license, 'CC BY-SA 2.0');
  });

  testWidgets('photo library renders localized Arabic categories and RTL layout',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('ar'),
      supportedLocales: [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: PhotoLibraryScreen(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('المدن'), findsOneWidget);
    expect(find.text('المطبخ'), findsOneWidget);
    expect(find.text('العمارة'), findsOneWidget);
    expect(find.text('Marrakech'), findsOneWidget);

    final directionality = tester.widget<Directionality>(
      find.descendant(
        of: find.byType(PhotoLibraryScreen),
        matching: find.byType(Directionality),
      ).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo cards open a credit sheet with author and license',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      home: PhotoLibraryScreen(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marrakech'));
    await tester.pumpAndSettle();

    expect(find.text('Petar Milošević'), findsOneWidget);
    expect(find.text('CC BY-SA 4.0'), findsOneWidget);
    expect(find.text('Author'), findsOneWidget);
    expect(find.text('License'), findsOneWidget);
    expect(find.text('Open source'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching categories shows the matching curated photos',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      home: PhotoLibraryScreen(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cuisine'));
    await tester.pumpAndSettle();
    expect(find.text('Tagine Chicken'), findsOneWidget);
    expect(find.text('Marrakech'), findsNothing);

    await tester.tap(find.text('Architecture'));
    await tester.pumpAndSettle();
    expect(find.text('Qarawiyyin'), findsOneWidget);
    expect(find.text('Tagine Chicken'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo library uses three columns on a wide viewport',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      home: PhotoLibraryScreen(),
    ));
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(find.byType(GridView).first);
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 3);
    expect(tester.takeException(), isNull);
  });
}
