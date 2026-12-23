import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/background_service.dart';
import 'package:workmanager/workmanager.dart';

void main() {
  group('BackgroundService.conditionForCode', () {
    test('maps clear, cloudy, fog, rain, snow and storm codes', () {
      expect(BackgroundService.conditionForCode(0), 'صحو');
      expect(BackgroundService.conditionForCode(1), 'غائم');
      expect(BackgroundService.conditionForCode(3), 'غائم');
      expect(BackgroundService.conditionForCode(45), 'ضباب');
      expect(BackgroundService.conditionForCode(48), 'ضباب');
      expect(BackgroundService.conditionForCode(51), 'رذاذ أو أمطار');
      expect(BackgroundService.conditionForCode(67), 'رذاذ أو أمطار');
      expect(BackgroundService.conditionForCode(71), 'ثلوج');
      expect(BackgroundService.conditionForCode(86), 'ثلوج');
      expect(BackgroundService.conditionForCode(95), 'عواصف رعدية');
      expect(BackgroundService.conditionForCode(99), 'عواصف رعدية');
    });

    test('uses the variable fallback for null and unclassified codes', () {
      expect(BackgroundService.conditionForCode(null), 'متغير');
      expect(BackgroundService.conditionForCode(4), 'متغير');
      expect(BackgroundService.conditionForCode(90), 'متغير');
    });

    test('localizes conditions in English, French and Spanish', () {
      expect(
        BackgroundService.conditionForCode(0, language: 'en'),
        'Clear',
      );
      expect(
        BackgroundService.conditionForCode(2, language: 'fr'),
        'Nuageux',
      );
      expect(
        BackgroundService.conditionForCode(45, language: 'es'),
        'Niebla',
      );
    });

    test('falls back to Arabic for unsupported languages', () {
      expect(
        BackgroundService.conditionForCode(0, language: 'de'),
        'صحو',
      );
    });
  });

  test('periodic work registration updates existing schedules', () {
    expect(
      BackgroundService.periodicWorkPolicy,
      ExistingPeriodicWorkPolicy.update,
    );
  });
}
