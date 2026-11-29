import 'package:flutter_test/flutter_test.dart';
import 'package:workmanager/workmanager.dart';

import '../lib/services/background_service.dart';

void main() {
  group('BackgroundService periodic WorkManager migration', () {
    test('updates the existing unique periodic request on app upgrades', () {
      expect(
        BackgroundService.periodicWorkPolicy,
        ExistingPeriodicWorkPolicy.update,
      );
    });

    test('keeps the unique task name stable for the existing request', () {
      expect(
        BackgroundService.uniqueTaskName,
        'sirsir-weather-refresh',
      );
    });
  });
}
