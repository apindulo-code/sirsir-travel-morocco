import 'dart:io';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sirsir_travel_morocco/main.dart';

void main() {
  test('all appTranslations entries provide complete EN/FR/ES values', () {
    expect(appTranslations, isNotEmpty);
    for (final entry in appTranslations.entries) {
      expect(entry.key.trim(), isNotEmpty, reason: 'Empty Arabic source key');
      expect(entry.value, hasLength(3),
          reason: 'Expected EN/FR/ES translations for: ${entry.key}');
      for (var locale = 0; locale < entry.value.length; locale++) {
        expect(entry.value[locale].trim(), isNotEmpty,
            reason: 'Empty locale index $locale for: ${entry.key}');
      }
    }
  });

  test('user-facing Text literals across lib are translated or explicitly exempt', () {
    final lib = Directory('lib');
    expect(lib.existsSync(), isTrue, reason: 'Run this test from the repository root');

    const approvedLiterals = <String>{
      'العربية',
      'English',
      'Français',
      'Español',
      'SirSir Travel Morocco',
      'SIIR SIIR TRAVEL MOROCCO',
      'SirSir',
      'ONCF',
      'CTM',
      'RAM',
      'ADM',
      'SONARGES',
      'FIFA',
      'Nusuk',
      'haj.gov.sa',
      'nusuk.sa',
      'OpenStreetMap contributors',
      'Google Maps',
      'Google',
      '•',
      '—',
      '-',
      '/',
    };

    final literalText = RegExp(
      r"""\bText\s*\(\s*(?:const\s+)?(['"])([^'"\n]*)\1""",
      multiLine: true,
    );
    final violations = <String>[];

    for (final entity in lib.listSync(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      for (final match in literalText.allMatches(source)) {
        final value = (match.group(2) ?? '').trim();
        if (value.isEmpty || value.contains(r'$')) continue;
        if (approvedLiterals.contains(value) || appTranslations.containsKey(value)) {
          continue;
        }
        final line = '\n'.allMatches(source.substring(0, match.start)).length + 1;
        violations.add('${entity.path}:$line — $value');
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Hardcoded user-facing Text literals must use tr()/appTranslations:\n'
          '${violations.join('\n')}',
    );
  });

  testWidgets('runtime translations and app direction stay correct in all four locales', (tester) async {
    const expectedTranslations = <String, String>{
      'ar': 'الحج والعمرة',
      'en': 'Hajj and Umrah',
      'fr': 'Hajj et Omra',
      'es': 'Hach y Umrah',
    };

    SharedPreferences.setMockInitialValues({});
    addTearDown(() => appLanguage.value = 'ar');

    for (final locale in ['ar', 'en', 'fr', 'es']) {
      appLanguage.value = locale;
      await tester.pumpWidget(
        const SirSirApp(useMockData: true, showTravelDashboard: false),
      );
      await tester.pump();

      expect(
        tr('الحج والعمرة'),
        expectedTranslations[locale],
        reason: 'Incorrect runtime translation for locale $locale',
      );

      final appDirection = tester.widget<Directionality>(
        find.byType(Directionality).first,
      );
      expect(
        appDirection.textDirection,
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        reason: 'Incorrect application text direction for locale $locale',
      );
    }
  });
}
