import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/main.dart';

void main() {
  test('every central appTranslations entry has all three non-Arabic locales', () {
    for (final entry in appTranslations.entries) {
      expect(
        entry.value.length,
        3,
        reason: 'Missing EN/FR/ES translations for: ${entry.key}',
      );
      for (var index = 0; index < entry.value.length; index++) {
        expect(
          entry.value[index].trim(),
          isNotEmpty,
          reason: 'Empty translation at locale index $index for: ${entry.key}',
        );
      }
    }
  });

  test('direct Text literals in main screens are translated or explicitly branded', () {
    final files = [
      'lib/main.dart',
      'lib/screens/fan_2030_hub_screen.dart',
      'lib/screens/hajj_umrah_screen.dart',
      'lib/widgets/v2_home_sections.dart',
    ];
    const approvedBrandLiterals = {
      'SirSir Travel Morocco',
      'SIIR SIIR TRAVEL MOROCCO',
      'العربية',
      'English',
      'Français',
      'Español',
      '•  ',
      'Nusuk',
      'haj.gov.sa',
      'nusuk.sa',
    };
    final pattern = RegExp(r"""Text\(\s*(?:const\s+)?(['"])([^'"\n]*)\1""");
    final violations = <String>[];

    for (final path in files) {
      final source = File(path).readAsStringSync();
      for (final match in pattern.allMatches(source)) {
        final literal = match.group(2) ?? '';
        if (literal.trim().isEmpty || literal.contains(r'$')) continue;
        if (approvedBrandLiterals.contains(literal) ||
            appTranslations.containsKey(literal)) {
          continue;
        }
        final line = '\n'.allMatches(source.substring(0, match.start)).length + 1;
        violations.add('$path:$line — $literal');
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Hardcoded Text strings without an appTranslations entry:\n${violations.join('\n')}',
    );
  });
}
