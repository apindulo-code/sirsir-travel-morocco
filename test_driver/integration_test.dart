import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await integrationDriver(
    onScreenshot: (String name, List<int> image, [Map<String, Object?>? args]) async {
      final output = Directory('build/screenshots')..createSync(recursive: true);
      final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${output.path}/$safeName.png');
      file.writeAsBytesSync(image, flush: true);
      // ignore: avoid_print
      print('SCREENSHOT_SAVED=${file.path} bytes=${image.length}');
      return image.isNotEmpty;
    },
  );
}
