import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/hajj_umrah_screen.dart';

void main() {
  const locales = <String, Map<String, String>>{
    'ar': {
      'title': 'فضاء الحج والعمرة',
      'preparation': 'الاستعداد والإحرام',
      'firstPoint': 'التحقق من جواز السفر والتأشيرة والتصاريح والتعليمات الصحية السارية.',
      'sources': 'المصادر الرسمية',
      'ministry': 'وزارة الحج والعمرة السعودية',
    },
    'en': {
      'title': 'Hajj and Umrah',
      'preparation': 'Preparation and Ihram',
      'firstPoint': 'Check passport, visa, permits and current health instructions.',
      'sources': 'Official resources',
      'ministry': 'Saudi Ministry of Hajj and Umrah',
    },
    'fr': {
      'title': 'Espace Hajj et Omra',
      'preparation': 'Préparation et Ihram',
      'firstPoint': 'Vérifiez le passeport, le visa, les autorisations et les consignes sanitaires en vigueur.',
      'sources': 'Sources officielles',
      'ministry': 'Ministère saoudien du Hajj et de la Omra',
    },
    'es': {
      'title': 'Espacio Hajj y Umrah',
      'preparation': 'Preparación e Ihram',
      'firstPoint': 'Comprueba el pasaporte, visado, permisos e instrucciones sanitarias vigentes.',
      'sources': 'Fuentes oficiales',
      'ministry': 'Ministerio saudí del Hajj y la Umrah',
    },
  };

  for (final locale in locales.entries) {
    testWidgets('Hajj guide renders ' + locale.key + ' content and expands its checklist',
        (tester) async {
      await tester.view.setPhysicalSize(const Size(900, 1600));
      await tester.view.setDevicePixelRatio(1);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(home: HajjUmrahScreen(language: locale.key)),
      );

      expect(find.text(locale.value['title']!), findsOneWidget);
      expect(find.text(locale.value['preparation']!), findsOneWidget);
      expect(find.text(locale.value['sources']!), findsOneWidget);
      expect(find.text(locale.value['ministry']!), findsOneWidget);
      expect(find.text('haj.gov.sa'), findsOneWidget);
      expect(find.text('nusuk.sa'), findsOneWidget);

      await tester.tap(find.text(locale.value['preparation']!));
      await tester.pumpAndSettle();
      expect(find.text(locale.value['firstPoint']!), findsOneWidget);
    });
  }
}
