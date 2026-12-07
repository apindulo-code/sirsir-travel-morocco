import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  group('isTravelWeatherCacheFresh', () {
    final now = DateTime(2026, 12, 7, 12);

    test('accepts cache younger than six hours on the same local date', () {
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

    test('rejects previous-day prayer times even when less than six hours old', () {
      expect(
        isTravelWeatherCacheFresh(DateTime(2026, 12, 7, 23), DateTime(2026, 12, 8, 1)),
        isFalse,
      );
    });

    test('rejects timestamps in the future', () {
      expect(
        isTravelWeatherCacheFresh(DateTime(2026, 12, 7, 12, 1), now),
        isFalse,
      );
    });
  });
}
