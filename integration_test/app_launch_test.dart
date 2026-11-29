import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sirsir_travel_morocco/main.dart' as app;

void _trace(String message) {
  // ignore: avoid_print
  print('[SIRSir integration ${DateTime.now().toIso8601String()}] $message');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android launches SirSir and renders the home screen', (tester) async {
    _trace('before app.main()');
    await app.main();
    _trace('after app.main()');
    await tester.pump(const Duration(milliseconds: 800));
    _trace('after first pump');
    await tester.pump();
    _trace('after second pump');
    final discoverCount = find.text('اكتشف المغرب معنا').evaluate().length;
    final searchCount = find.text('ابحث عن رحلتك').evaluate().length;
    _trace('finder counts: discover=$discoverCount, search=$searchCount');
    expect(discoverCount, 1);
    expect(searchCount, 1);
    _trace('home screen assertions passed');
  });
}
