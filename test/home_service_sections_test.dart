import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/widgets/home_service_sections.dart';

void main() {
  testWidgets('home service tiles display four primary services and navigate',
      (tester) async {
    var fan = 0;
    var discover = 0;
    var bookings = 0;
    var transport = 0;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [
          Locale('ar'),
          Locale('en'),
          Locale('fr'),
          Locale('es'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: SizedBox(
            height: 160,
            child: HomeServiceGrid(
              onFanHub: () => fan++,
              onDiscover: () => discover++,
              onBookings: () => bookings++,
              onTransport: () => transport++,
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('مركز المشجعين'), findsOneWidget);
    expect(find.textContaining('الوجهات'), findsOneWidget);
    expect(find.textContaining('الحجوزات'), findsOneWidget);
    expect(find.textContaining('النقل'), findsOneWidget);

    await tester.tap(find.textContaining('مركز المشجعين'));
    await tester.tap(find.textContaining('الوجهات'));
    await tester.tap(find.textContaining('الحجوزات'));
    await tester.tap(find.textContaining('النقل'));

    expect(fan, 1);
    expect(discover, 1);
    expect(bookings, 1);
    expect(transport, 1);
  });

  testWidgets('World Cup banner displays localized content and responds to tap',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: const [
          Locale('ar'),
          Locale('en'),
          Locale('fr'),
          Locale('es'),
        ],
        home: Scaffold(
          body: Fan2030PromoBanner(onTap: () => tapped = true),
        ),
      ),
    );

    expect(find.text('Coupe du monde 2030'), findsOneWidget);
    expect(find.text('Maroc, Espagne, Portugal'), findsOneWidget);
    await tester.tap(find.text('Découvrir'));
    expect(tapped, isTrue);
  });
}
