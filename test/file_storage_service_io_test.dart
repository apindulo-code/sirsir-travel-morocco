import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/file_storage_service_io.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  group('FileStorageServicePlatform Android/iOS implementation', () {
    late Directory temporaryDirectory;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp('sirsir-storage-');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProvider, (call) async {
        return temporaryDirectory.path;
      });
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProvider, null);
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    test('sanitizes path traversal and reserved filename characters', () {
      expect(
        FileStorageServicePlatform.sanitizeFileName('../../trip:report?.txt'),
        'trip_report_.txt',
      );
      expect(
        FileStorageServicePlatform.sanitizeFileName('東京'),
        'sirsir-export.txt',
      );
    });

    test('writes text into the application documents directory', () async {
      final path = await FileStorageServicePlatform.saveTextFile(
        fileName: 'travel report.txt',
        contents: 'SirSir export',
      );

      expect(path, '${temporaryDirectory.path}/travel_report.txt');
      expect(await File(path).readAsString(), 'SirSir export');
    });

    test('rejects sharing a file that does not exist', () async {
      await expectLater(
        FileStorageServicePlatform.shareFile(
          '${temporaryDirectory.path}/missing.txt',
        ),
        throwsA(isA<FileSystemException>()),
      );
    });
  });
}
