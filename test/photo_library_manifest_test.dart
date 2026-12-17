import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/photo_library_screen.dart';

void main() {
  test('photo-library manifest has the seven requested categories and counts', () {
    expect(photoLibraryCategories.map((category) => category.id).toList(), ['city', 'food', 'arch', 'culture', 'nature', 'craft', 'transport']);
    const expected = <String, int>{'city': 9, 'food': 9, 'arch': 7, 'culture': 7, 'nature': 7, 'craft': 6, 'transport': 6};
    expect(photoLibraryItems, hasLength(51));
    for (final entry in expected.entries) {
      expect(photoLibraryItems.where((item) => item.category == entry.key).length, entry.value, reason: 'Unexpected count for ${entry.key}');
    }
    for (final item in photoLibraryItems) {
      expect(item.author.trim(), isNotEmpty, reason: 'Missing author for ${item.assetPath}');
      expect(item.sourceUrl, startsWith('https://commons.wikimedia.org/wiki/File:'));
      expect(RegExp(r'^(CC BY(?:-SA)? [234]\.0|CC0|Public domain)$').hasMatch(item.license), isTrue, reason: 'Unapproved license ${item.license}');
    }
  });
}
