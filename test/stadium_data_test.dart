import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/models/stadium.dart';

void main() {
  group('Morocco stadium data integrity', () {
    final now = DateTime(2026, 12, 7);

    test('candidate status remains independent from operational status', () {
      expect(stadiums, hasLength(6));
      expect(stadiums.every((item) => item.status == 'candidate'), isTrue);
      expect(
        stadiums.every((item) => item.operationalStatus == 'verification_pending'),
        isTrue,
      );
      expect(stadiums.every((item) => item.targetCapacity == null), isTrue);
      expect(stadiums.every((item) => item.nominationStatusLabel == 'مرشح'), isTrue);
      expect(
        stadiums.every((item) => item.operationalStatusLabel == 'قيد التحقق'),
        isTrue,
      );
      expect(validateStadiumData(stadiums, now: now), isEmpty);
    });

    test('ready stadium requires a positive target capacity', () {
      const missingCapacity = Stadium(
        name: 'Test Stadium',
        city: 'Test City',
        capacity: 'غير متحقق',
        description: 'Test data',
        status: 'candidate',
        operationalStatus: 'ready',
      );
      expect(
        validateStadiumData([missingCapacity], now: now),
        contains('Ready stadium requires a verified target capacity: Test Stadium'),
      );

      final verifiedCapacity = Stadium(
        name: 'Ready Stadium',
        city: 'Test City',
        capacity: '42,000',
        description: 'Test data',
        status: 'candidate',
        operationalStatus: 'ready',
        targetCapacity: 42000,
        lastVerified: DateTime(2026, 12, 5),
      );
      expect(validateStadiumData([verifiedCapacity], now: now), isEmpty);
    });

    test('requires verification dates for confirmed nominations and capacities', () {
      final missingDate = Stadium(
        name: 'Undated Stadium',
        city: 'Test City',
        capacity: '45,000',
        description: 'Test data',
        targetCapacity: 45000,
      );
      expect(
        validateStadiumData([missingDate], now: now),
        contains('Target capacity requires a verification date: Undated Stadium'),
      );

      const unverifiedConfirmation = Stadium(
        name: 'Unverified Confirmation',
        city: 'Test City',
        capacity: 'غير متحقق',
        description: 'Test data',
        status: 'confirmed',
      );
      expect(
        validateStadiumData([unverifiedConfirmation], now: now),
        contains('Confirmed nomination requires a verification date: Unverified Confirmation'),
      );
    });

    test('rejects invalid capacity and future verification dates', () {
      final invalid = Stadium(
        name: 'Invalid Stadium',
        city: 'Test City',
        capacity: 'غير متحقق',
        description: 'Test data',
        targetCapacity: -1,
        lastVerified: DateTime(2026, 12, 8),
      );
      expect(
        validateStadiumData([invalid], now: now),
        containsAll([
          'Target capacity must be positive for Invalid Stadium',
          'Last-verified date is in the future for Invalid Stadium',
        ]),
      );
    });
  });
}
