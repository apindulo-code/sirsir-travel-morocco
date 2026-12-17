import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/photo_library_screen.dart';

void main() {
  test('all 51 curated photo-library assets exist and are optimized', () {
    expect(photoLibraryItems, hasLength(51));
    final paths = photoLibraryItems.map((item) => item.assetPath).toSet();
    expect(paths, hasLength(51));
    for (final item in photoLibraryItems) {
      final file = File(item.assetPath);
      expect(file.existsSync(), isTrue, reason: 'Missing ${item.assetPath}');
      expect(file.lengthSync(), lessThan(500000), reason: '${item.assetPath} exceeds 500 KB');
    }
  });
}
