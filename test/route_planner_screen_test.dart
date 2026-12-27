import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/route_planner_screen.dart';

void main() {
  const locales = <String, Map<String, String>>{
    'ar': {
      'title': 'مخطط الطريق داخل المغرب',
      'origin': 'مدينة الانطلاق',
      'destination': 'مدينة الوصول',
      'calculate': 'احسب الطريق',
      'googleMaps': 'افتح الاتجاهات في خرائط Google',
    },
    'en': {
      'title': 'Route planner in Morocco',
      'origin': 'Departure city',
      'destination': 'Destination city',
      'calculate': 'Calculate route',
      'googleMaps': 'Open directions in Google Maps',
    },
    'fr': {
      'title': 'Planificateur d’itinéraire au Maroc',
      'origin': 'Ville de départ',
      'destination': 'Ville d’arrivée',
      'calculate': 'Calculer l’itinéraire',
      'googleMaps': 'Ouvrir l’itinéraire dans Google Maps',
    },
    'es': {
      'title': 'Planificador de rutas en Marruecos',
      'origin': 'Ciudad de salida',
      'destination': 'Ciudad de destino',
      'calculate': 'Calcular ruta',
      'googleMaps': 'Abrir indicaciones en Google Maps',
    },
  };

  for (final locale in locales.entries) {
    testWidgets('route planner renders its main controls in ${locale.key}',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: RoutePlannerScreen(language: locale.key),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(locale.value['title']!), findsOneWidget);
      expect(find.text(locale.value['origin']!), findsOneWidget);
      expect(find.text(locale.value['destination']!), findsOneWidget);
      expect(find.text(locale.value['calculate']!), findsOneWidget);
      expect(find.text(locale.value['googleMaps']!), findsOneWidget);
      expect(find.byTooltip(locale.key == 'ar'
          ? 'تبديل المدينتين'
          : locale.key == 'en'
              ? 'Swap cities'
              : locale.key == 'fr'
                  ? 'Inverser les villes'
                  : 'Intercambiar ciudades'), findsOneWidget);
    });
  }

  testWidgets('route planner rejects identical departure and destination',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: RoutePlannerScreen(language: 'en')),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final destination = find.byType(DropdownButtonFormField<String>).last;
    await tester.tap(destination);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('طنجة').last);
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Calculate route'));
    await tester.pump();

    expect(
      find.text('Choose two different cities.'),
      findsOneWidget,
    );
  });

  testWidgets('route planner swaps cities and translates the complete origin list', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: RoutePlannerScreen(language: 'en')),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Swap cities'));
    await tester.pump();
    expect(find.text('Casablanca'), findsOneWidget);
    expect(find.text('طنجة'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Rabat'), findsOneWidget);
    expect(find.text('Marrakech'), findsOneWidget);
    expect(find.text('Fez'), findsOneWidget);

    await tester.tap(find.text('Rabat').last);
    await tester.pump();
    expect(find.text('Rabat'), findsOneWidget);
  });

}
