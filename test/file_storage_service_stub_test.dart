import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/file_storage_service_stub.dart';

void main() {
  group('FileStorageServicePlatform web fallback', () {
    test('sanitizes unsafe filename characters and whitespace', () {
      expect(
        FileStorageServicePlatform.sanitizeFileName(' Summer trip/2026?.txt '),
        'Summer_trip_2026_.txt',
      );
    });

    test('uses the default filename when sanitization leaves no characters', () {
      expect(FileStorageServicePlatform.sanitizeFileName('  /:*?  '),
          'sirsir-export.txt');
      expect(FileStorageServicePlatform.sanitizeFileName('東京'), 
          'sirsir-export.txt');
    });

    test('rejects local text-file saving without accessing a filesystem', () {
      expect(
        FileStorageServicePlatform.saveTextFile(
          fileName: 'report.txt',
          contents: 'content',
        ),
        throwsA(
          isA<UnsupportedError>().having(
            (error) => error.message,
            'message',
            'Local file storage is available on Android and iOS.',
          ),
        ),
      );
    });

    test('rejects native file sharing on web', () {
      expect(
        FileStorageServicePlatform.shareFile(
          '/not-a-real-path/report.txt',
          text: 'share text',
          subject: 'Report',
        ),
        throwsA(
          isA<UnsupportedError>().having(
            (error) => error.message,
            'message',
            'File sharing is available on Android and iOS.',
          ),
        ),
      );
    });

    test('rejects save-and-share on web', () {
      expect(
        FileStorageServicePlatform.saveAndShareText(
          fileName: 'report.txt',
          contents: 'content',
          subject: 'Report',
        ),
        throwsA(
          isA<UnsupportedError>().having(
            (error) => error.message,
            'message',
            'File sharing is available on Android and iOS.',
          ),
        ),
      );
    });
  });
}
