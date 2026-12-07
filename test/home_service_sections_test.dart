import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/widgets/home_service_sections.dart';

Widget _localizedApp(Locale locale, Widget child) {
  return MaterialApp(
    locale: locale,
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
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('home service tiles display four primary services and navigate',
      (tester) async {
    var fan = 0;
    var discover = 0;
    var bookings = 0;
    var transport = 0;

    await tester.pumpWidget(
      _localizedApp(
        const Locale('ar'),
        SizedBox(
          height: 300,
          child: HomeServiceGrid(
            onFanHub: () => fan++,
            onDiscover: () => discover++,
            onBookings: () => bookings++,
            onTransport: () => transport++,
          ),
        ),
      ),
    );

    expect(find.textContaining('المغرب 2030'), findsOneWidget);
    expect(find.textContaining('اكتشف الوجهات'), findsOneWidget);
    expect(find.textContaining('التذاكر والحجوزات'), findsOneWidget);
    expect(find.textContaining('النقل والطرق'), findsOneWidget);

    await tester.tap(find.textContaining('المغرب 2030'));
    await tester.tap(find.textContaining('اكتشف الوجهات'));
    await tester.tap(find.textContaining('التذاكر والحجوزات'));
    await tester.tap(find.textContaining('النقل والطرق'));

    expect(fan, 1);
    expect(discover, 1);
    expect(bookings, 1);
    expect(transport, 1);
  });

  testWidgets('World Cup banner displays localized content and responds to tap',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _localizedApp(
        const Locale('fr'),
        Fan2030PromoBanner(onTap: () => tapped = true),
      ),
    );

    expect(find.text('Le Maroc vers 2030'), findsOneWidget);
    expect(find.text('Stades, villes hôtes et réseau de transport'), findsOneWidget);
    await tester.tap(find.text('Voir le guide 2030'));
    expect(tapped, isTrue);
  });
  testWidgets('home service grid localizes all four supported languages', (tester) async {
    const cases = <(Locale, List<String>)>[
      (Locale('en'), ['Morocco 2030', 'Explore destinations', 'Tickets & bookings', 'Transport & roads']),
      (Locale('fr'), ['Maroc 2030', 'Explorer les destinations', 'Billets et réservations', 'Transport et routes']),
      (Locale('es'), ['Marruecos 2030', 'Explorar destinos', 'Billetes y reservas', 'Transporte y carreteras']),
    ];

    for (final item in cases) {
      await tester.pumpWidget(
        _localizedApp(
          item.$1,
          SizedBox(
            height: 300,
            child: HomeServiceGrid(
              onFanHub: () {},
              onDiscover: () {},
              onBookings: () {},
              onTransport: () {},
            ),
          ),
        ),
      );
      for (final label in item.$2) {
        expect(find.textContaining(label), findsOneWidget);
      }
    }
  });

}
