import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/file_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  late Directory documentsDirectory;
  late Directory temporaryDirectory;

  setUp(() async {
    documentsDirectory =
        await Directory.systemTemp.createTemp('sirsir-facade-docs-');
    temporaryDirectory =
        await Directory.systemTemp.createTemp('sirsir-facade-cache-');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return documentsDirectory.path;
      }
      if (call.method == 'getTemporaryDirectory') {
        return temporaryDirectory.path;
      }
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
    if (await documentsDirectory.exists()) {
      await documentsDirectory.delete(recursive: true);
    }
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  group('FileStorageService cross-platform facade', () {
    test('forwards filename sanitization to the platform implementation', () {
      expect(
        FileStorageService.sanitizeFileName('../travel report?.txt'),
        'travel_report_.txt',
      );
    });

    test('forwards text saving and returns the saved file path', () async {
      final path = await FileStorageService.saveTextFile(
        fileName: 'trip report.txt',
        contents: 'SirSir facade export',
      );

      expect(path, '${documentsDirectory.path}/trip_report.txt');
      expect(await File(path).readAsString(), 'SirSir facade export');
    });

    test('forwards sharing and preserves missing-plugin errors', () async {
      final savedFile = File('${documentsDirectory.path}/existing.txt');
      await savedFile.writeAsString('share me');

      await expectLater(
        FileStorageService.shareFile(
          savedFile.path,
          text: 'Travel report',
          subject: 'SirSir',
        ),
        throwsA(anything),
      );
      expect(
        await File('${temporaryDirectory.path}/existing.txt').exists(),
        isTrue,
      );
    });

    test('save-and-share forwards both operations through the facade', () async {
      await expectLater(
        FileStorageService.saveAndShareText(
          fileName: 'combined.txt',
          contents: 'combined export',
          subject: 'SirSir export',
        ),
        throwsA(anything),
      );

      expect(
        await File('${documentsDirectory.path}/combined.txt').readAsString(),
        'combined export',
      );
      expect(
        await File('${temporaryDirectory.path}/combined.txt').exists(),
        isTrue,
      );
    });
  });
}
