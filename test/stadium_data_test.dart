import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/models/stadium.dart';

void main() {
  group('Morocco stadium data integrity', () {
    final now = DateTime(2026, 12, 7);

    test('candidate status remains independent from operational status', () {
      expect(stadiums, hasLength(6));
      expect(stadiums.every((item) => item.status == 'candidate'), isTrue);
      expect(stadiums.first.operationalStatus, 'under_construction');
      expect(
        stadiums.skip(1).every((item) => item.operationalStatus == 'verification_pending'),
        isTrue,
      );
      expect(stadiums.every((item) => item.targetCapacity == null), isTrue);
      expect(stadiums.first.sourceUrl, 'https://www.cg.gov.ma/fr/node/11479');
      expect(
        stadiums.skip(1).every((item) => item.sourceUrl == 'https://www.sonarges.ma/horizon-2030/'),
        isTrue,
      );
      expect(
        stadiums.every((item) => item.lastVerified == DateTime(2026, 12, 7)),
        isTrue,
      );
      expect(stadiums.first.name, 'ملعب الحسن الثاني الكبير');
      expect(stadiums.every((item) => item.nominationStatusLabel == 'مرشح ضمن برنامج تأهيل SONARGES'), isTrue);
      expect(stadiums.first.operationalStatusLabel, 'قيد الإنشاء');
      expect(
        stadiums.skip(1).every((item) => item.operationalStatusLabel == 'قيد التحقق'),
        isTrue,
      );
      expect(validateStadiumData(stadiums, now: now), isEmpty);
    });

    test('ready stadium requires a positive target capacity', () {
      final missingCapacity = Stadium(
        name: 'Test Stadium',
        city: 'Test City',
        capacity: 'غير متحقق',
        description: 'Test data',
        status: 'candidate',
        operationalStatus: 'ready',
        lastVerified: DateTime(2026, 12, 5),
        sourceUrl: 'https://www.sonarges.ma/horizon-2030/',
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
        sourceUrl: 'https://www.sonarges.ma/horizon-2030/',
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
        sourceUrl: 'https://www.sonarges.ma/horizon-2030/',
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
        sourceUrl: 'https://www.sonarges.ma/horizon-2030/',
      );
      expect(
        validateStadiumData([invalid], now: now),
        containsAll([
          'Target capacity must be positive for Invalid Stadium',
          'Last-verified date is in the future for Invalid Stadium',
        ]),
      );
    });

    test('reports duplicate names, unknown statuses and missing candidate evidence', () {
      const first = Stadium(
        name: 'Duplicate', city: 'Test', capacity: 'Unknown',
        description: 'Fixture', status: 'unlisted',
        operationalStatus: 'unlisted',
      );
      const second = Stadium(
        name: 'Duplicate', city: 'Test', capacity: 'Unknown',
        description: 'Fixture', status: 'candidate',
        operationalStatus: 'verification_pending',
      );
      final errors = validateStadiumData([first, second], now: now);

      expect(errors, contains('Duplicate stadium name: Duplicate'));
      expect(errors, contains('Invalid nomination status for Duplicate'));
      expect(errors, contains('Invalid operational status for Duplicate'));
      expect(errors, contains('Candidate stadium requires a source URL: Duplicate'));
      expect(errors, contains('Candidate stadium requires a verification date: Duplicate'));
    });

    test('status labels use explicit safe fallbacks for unknown values', () {
      const stadium = Stadium(
        name: 'Unknown', city: 'Test', capacity: 'Unknown',
        description: 'Fixture', status: 'unexpected',
        operationalStatus: 'unexpected',
      );
      expect(stadium.nominationStatusLabel, 'قيد التحقق');
      expect(stadium.operationalStatusLabel, 'قيد التحقق');
    });
  });
}
