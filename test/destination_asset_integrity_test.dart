import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/data/tourist_places_data.dart';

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
    'assets/images/destinations/hassan_ii_mosque.jpg',
    'assets/images/destinations/hassan_tower.jpg',
    'assets/images/destinations/jemaa_elfna.jpg',
    'assets/images/destinations/hercules_caves.jpeg',
    'assets/images/destinations/cabo_negro.jpg',
    'assets/images/destinations/ras_el_maa.jpg',
    'assets/images/destinations/bab_boujloud.jpg',
    'assets/images/destinations/cap_spartel.jpg',
    'assets/images/destinations/kasbah_agadir.jpg',
    'assets/images/destinations/tgv.jpg',
    'assets/images/destinations/tramway.jpg',
    'assets/images/destinations/airplane.jpg',
    'assets/images/destinations/kaaba.jpg',
    'assets/images/destinations/kaaba_2.jpg',
    'assets/images/destinations/stadium_tanger.jpg',
    'assets/images/destinations/stadium_tanger_outside.jpg',
    'assets/images/destinations/stadium_marrakech.jpg',
    'assets/images/destinations/stadium_moulay_abdellah_rabat.jpg',
    'assets/images/destinations/stadium_adrar_agadir.jpg',
    'assets/images/destinations/stadium_fes.jpg',
    'assets/images/destinations/ctm_bus_front.jpg',
    'assets/images/destinations/ctm_bus_rear.jpg',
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

  test('the ten requested photos are mapped to their intended destinations', () {
    final byName = {
      for (final place in touristPlaces) place.name: place,
    };

    const expected = <String, String>{
      'مسجد الحسن الثاني':
          'assets/images/destinations/hassan_ii_mosque.jpg',
      'صومعة حسان': 'assets/images/destinations/hassan_tower.jpg',
      'ساحة جامع الفنا': 'assets/images/destinations/jemaa_elfna.jpg',
      'رأس الماء': 'assets/images/destinations/ras_el_maa.jpg',
      'مغارة هرقل': 'assets/images/destinations/hercules_caves.jpeg',
      'الرأس الأسود': 'assets/images/destinations/cabo_negro.jpg',
      'باب بوجلود': 'assets/images/destinations/bab_boujloud.jpg',
      'رأس سبارطيل': 'assets/images/destinations/cap_spartel.jpg',
      'قصبة أكادير أوفلا': 'assets/images/destinations/kasbah_agadir.jpg',
      'مرزوكة وبوابة عرق الشبي': 'assets/images/destinations/merzouga.jpg',
    };

    for (final entry in expected.entries) {
      expect(byName[entry.key]?.imageAsset, entry.value, reason: entry.key);
    }
    expect(byName['الرأس الأسود']?.city, 'طنجة');
  });
}
