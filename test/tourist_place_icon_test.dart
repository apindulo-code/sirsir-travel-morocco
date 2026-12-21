import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/models/tourist_place.dart';

TouristPlace _place(String name) => TouristPlace(
      name: name,
      city: 'مدينة الاختبار',
      description: 'وجهة اختبارية',
      latitude: 0,
      longitude: 0,
    );

void main() {
  group('TouristPlace.icon', () {
    test('uses a landmark icon for kasbahs and palaces', () {
      expect(_place('قصبة الأوداية').icon, Icons.account_balance_rounded);
      expect(_place('قصر آيت بن حدو').icon, Icons.account_balance_rounded);
    });

    test('uses a water icon for waterfalls, bays and Ras El Ma', () {
      expect(_place('شلالات أوزود').icon, Icons.water_rounded);
      expect(_place('خليج الداخلة').icon, Icons.water_rounded);
      expect(_place('رأس الماء').icon, Icons.water_rounded);
    });

    test('uses a landscape icon for caves', () {
      expect(_place('مغارة هرقل').icon, Icons.landscape_rounded);
    });

    test('uses a city icon for medinas and complexes', () {
      expect(_place('مدينة فاس العتيقة').icon, Icons.location_city_rounded);
      expect(_place('مركب سياحي').icon, Icons.location_city_rounded);
    });

    test('uses the generic place icon for other destinations', () {
      expect(_place('شاطئ اسطيحات').icon, Icons.place_rounded);
    });
  });
}
