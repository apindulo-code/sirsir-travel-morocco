import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/travel_dashboard.dart';

void main() {
  group('addTravelTideExtremes', () {
    test('finds high and low values and classifies the next forecast level', () {
      final now = DateTime.now();
      final times = List.generate(
        3,
        (index) => now.add(Duration(hours: index + 2)).toIso8601String(),
      );

      for (final fixture in <({List<double> levels, String? activity})>[
        (levels: [0.8, 0.1, 0.4], activity: 'high'),
        (levels: [0.45, 0.1, 0.8], activity: 'moderate'),
        (levels: [0.1, 0.8, 0.4], activity: 'low'),
        (levels: [0.4, 0.4, 0.4], activity: null),
      ]) {
        final result = addTravelTideExtremes({
          'hourly': {
            'time': times,
            'sea_level_height_msl': fixture.levels,
          },
          'source': 'test-fixture',
        });

        final extremes = result['tide_extremes'] as Map<String, dynamic>;
        expect((extremes['high'] as Map)['value'], fixture.levels.reduce((a, b) => a > b ? a : b));
        expect((extremes['low'] as Map)['value'], fixture.levels.reduce((a, b) => a < b ? a : b));
        expect(extremes['fish_activity_estimate'], fixture.activity);
        expect(result['source'], 'test-fixture');
      }
    });

    test('uses the first numeric level when every observation is in the past', () {
      final now = DateTime.now();
      final result = addTravelTideExtremes({
        'hourly': {
          'time': [
            now.subtract(const Duration(hours: 3)).toIso8601String(),
            now.subtract(const Duration(hours: 2)).toIso8601String(),
            now.subtract(const Duration(hours: 1)).toIso8601String(),
          ],
          'sea_level_height_msl': ['missing', 0.9, 0.2],
        },
      });

      final extremes = result['tide_extremes'] as Map<String, dynamic>;
      expect(extremes['fish_activity_estimate'], 'high');
      expect((extremes['high'] as Map)['value'], 0.9);
      expect((extremes['low'] as Map)['value'], 0.2);
    });

    test('returns the original payload when hourly data is absent or malformed', () {
      final noHourly = <String, dynamic>{'current': {'wave_height': 0.4}};
      final wrongHourly = <String, dynamic>{'hourly': 'invalid'};
      final mismatched = <String, dynamic>{
        'hourly': {
          'time': ['2026-12-29T10:00:00'],
          'sea_level_height_msl': [0.2, 0.4],
        },
      };
      final invalidRows = <String, dynamic>{
        'hourly': {
          'time': ['not-a-date', 'also-not-a-date'],
          'sea_level_height_msl': [null, 'invalid'],
        },
      };

      expect(identical(addTravelTideExtremes(noHourly), noHourly), isTrue);
      expect(identical(addTravelTideExtremes(wrongHourly), wrongHourly), isTrue);
      expect(identical(addTravelTideExtremes(mismatched), mismatched), isTrue);
      expect(identical(addTravelTideExtremes(invalidRows), invalidRows), isTrue);
    });
  });
}
