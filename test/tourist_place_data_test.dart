import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/data/tourist_places_data.dart';

void main() {
  test('national destination records have valid coordinates and source links', () {
    final sourcedNames = <String>{
      'قصر آيت بن حدو',
      'مدينة الصويرة العتيقة',
      'موقع وليلي الأثري',
      'شلالات أوزود',
      'مرزوكة وبوابة عرق الشبي',
      'خليج الداخلة',
    };
    final sourced = touristPlaces.where((place) => sourcedNames.contains(place.name)).toList();

    expect(sourced, hasLength(6));
    for (final place in sourced) {
      expect(place.imageAsset, isNotNull, reason: place.name);
      expect(
        place.imageAsset!.endsWith('.webp') || place.imageAsset!.endsWith('.jpg'),
        isTrue,
        reason: place.name,
      );
      expect(place.sourceUrl, isNotNull, reason: place.name);
      expect(Uri.tryParse(place.sourceUrl!), isNotNull, reason: place.name);
      expect(place.latitude, inInclusiveRange(-90, 90), reason: place.name);
      expect(place.longitude, inInclusiveRange(-180, 180), reason: place.name);
    }
  });

  test('Stehat destination uses the corrected Arabic spelling', () {
    final stehat = touristPlaces.singleWhere((place) => place.city == 'اسطيحات');
    expect(stehat.name, 'شاطئ اسطيحات');
    expect(stehat.imageAsset, 'assets/images/destinations/stehat.webp');
    expect(touristPlaces.where((place) => place.city == 'اشطيحات'), isEmpty);
  });

  test('Morocco discovery includes northern, imperial, coastal and Saharan regions', () {
    final cities = touristPlaces.map((place) => place.city).toSet();
    expect(cities, containsAll(['طنجة', 'تطوان', 'شفشاون', 'مراكش', 'فاس']));
    expect(cities, containsAll(['الصويرة', 'مرزوكة', 'الداخلة', 'أزيلال']));
  });
}
