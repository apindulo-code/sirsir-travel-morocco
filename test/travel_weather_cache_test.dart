import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  group('isTravelWeatherCacheFresh', () {
    final now = DateTime(2026, 12, 7, 12);

    test('accepts weather cache younger than six hours', () {
      expect(
        isTravelWeatherCacheFresh(DateTime(2026, 12, 7, 7), now),
        isTrue,
      );
    });

    test('rejects cache older than six hours', () {
      expect(
        isTravelWeatherCacheFresh(DateTime(2026, 12, 7, 5, 59), now),
        isFalse,
      );
    });

    test('accepts weather cache across midnight when younger than six hours', () {
      expect(
        isTravelWeatherCacheFresh(DateTime(2026, 12, 7, 23), DateTime(2026, 12, 8, 1)),
        isTrue,
      );
    });

    test('rejects timestamps in the future', () {
      expect(
        isTravelWeatherCacheFresh(DateTime(2026, 12, 7, 12, 1), now),
        isFalse,
      );
    });
  });
  group('isTravelPrayerTimesCacheFresh', () {
    final now = DateTime(2026, 12, 7, 12);

    test('accepts prayer times from the same local day when younger than six hours', () {
      expect(
        isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 7, 7), now),
        isTrue,
      );
    });

    test('rejects previous-day prayer times even when less than six hours old', () {
      expect(
        isTravelPrayerTimesCacheFresh(
          DateTime(2026, 12, 6, 23),
          DateTime(2026, 12, 7, 1),
        ),
        isFalse,
      );
    });

    test('rejects prayer times at or beyond six hours', () {
      expect(
        isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 7, 6), now),
        isFalse,
      );
    });

    test('rejects future prayer timestamps', () {
      expect(
        isTravelPrayerTimesCacheFresh(DateTime(2026, 12, 7, 12, 1), now),
        isFalse,
      );
    });
  });

}
