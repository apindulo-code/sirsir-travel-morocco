import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const destinationAssets = <String>[
    'assets/images/destinations/tetouan.webp',
    'assets/images/destinations/chefchaouen.webp',
    'assets/images/destinations/tangier.webp',
    'assets/images/destinations/al-hoceima.webp',
    'assets/images/destinations/stehat.webp',
    'assets/images/destinations/oued-laou.webp',
    'assets/images/destinations/asilah.webp',
    'assets/images/destinations/ait_benhaddou.jpg',
    'assets/images/destinations/essaouira.jpg',
    'assets/images/destinations/volubilis.jpg',
    'assets/images/destinations/ouzoud.jpg',
    'assets/images/destinations/merzouga.jpg',
    'assets/images/destinations/dakhla.jpg',
  ];

  test('all destination image assets are bundled and decodable', () async {
    for (final assetPath in destinationAssets) {
      final data = await rootBundle.load(assetPath);
      expect(data.lengthInBytes, greaterThan(1024), reason: assetPath);

      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0), reason: assetPath);
      expect(frame.image.height, greaterThan(0), reason: assetPath);

      frame.image.dispose();
      codec.dispose();
    }
  });
}
