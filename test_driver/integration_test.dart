import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await integrationDriver(
    responseDataCallback: (data) async {
      final screenshots = data['screenshots'] as List<dynamic>? ?? [];
      final output = Directory('build/screenshots')..createSync(recursive: true);
      for (final item in screenshots) {
        final screenshot = item as Map<String, dynamic>;
        final name = (screenshot['name'] as String).replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
        final bytes = base64Decode(screenshot['bytes'] as String);
        File('${output.path}/$name.png').writeAsBytesSync(bytes, flush: true);
        // Report the actual output file for the CI log.
        // ignore: avoid_print
        print('SCREENSHOT_SAVED=${output.path}/$name.png bytes=${bytes.length}');
      }
      if (screenshots.length < 2) {
        throw StateError('Expected two screenshots; received ${screenshots.length}.');
      }
    },
  );
}
