import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirsir_travel_morocco/services/fan2030_ai_service.dart';

void main() {
  group('Fan2030AiService', () {
    test('sends the Firebase bearer token and language to the secure Worker', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), 'https://worker.example.test/api/chat');
        expect(request.headers['Authorization'], 'Bearer firebase-test-id-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body, {'message': 'Plan a trip', 'language': 'ar'});
        return http.Response(
          jsonEncode({'reply': 'مرحبا بك'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = Fan2030AiService(
        client: client,
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () async => 'firebase-test-id-token',
      );
      expect(await service.ask(message: ' Plan a trip ', language: 'ar'), 'مرحبا بك');
      service.dispose();
    });

    test('rejects empty or oversized messages and unsupported languages before network use', () async {
      var calls = 0;
      final service = Fan2030AiService(
        client: MockClient((_) async { calls++; return http.Response('{}', 200); }),
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () async => 'token',
      );
      await expectLater(service.ask(message: '  ', language: 'ar'), throwsA(isA<Fan2030AiException>()));
      await expectLater(service.ask(message: List<String>.filled(2001, 'x').join(), language: 'en'), throwsA(isA<Fan2030AiException>()));
      await expectLater(service.ask(message: 'Hello', language: 'de'), throwsA(isA<Fan2030AiException>()));
      expect(calls, 0);
      service.dispose();
    });

    test('does not send a request without a Firebase token', () async {
      var calls = 0;
      final service = Fan2030AiService(
        client: MockClient((_) async { calls++; return http.Response('{}', 200); }),
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () async => null,
      );
      await expectLater(service.ask(message: 'Hello', language: 'en'), throwsA(isA<Fan2030AiException>()));
      expect(calls, 0);
      service.dispose();
    });

    test('maps a disabled Worker assistant to a safe localized message', () async {
      final service = Fan2030AiService(
        client: MockClient((_) async => http.Response(
          jsonEncode({'error': 'assistant_unavailable'}),
          503,
        )),
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () async => 'token',
      );
      await expectLater(
        service.ask(message: 'Hello', language: 'en'),
        throwsA(isA<Fan2030AiException>().having(
          (error) => error.message,
          'message',
          contains('offline phrasebook'),
        )),
      );
      service.dispose();
    });

    test('rejects non-HTTPS endpoints before token retrieval or HTTP request', () async {
      var httpCalls = 0;
      var tokenCalls = 0;
      final service = Fan2030AiService(
        client: MockClient((_) async {
          httpCalls++;
          return http.Response(jsonEncode({'reply': 'must not be sent'}), 200);
        }),
        endpoint: 'http://example.test/api/chat',
        tokenProvider: () async {
          tokenCalls++;
          return 'sensitive-firebase-token';
        },
      );
      await expectLater(
        service.ask(message: 'Hello', language: 'en'),
        throwsA(isA<Fan2030AiException>()),
      );
      expect(httpCalls, 0);
      expect(tokenCalls, 0);
      service.dispose();
    });

    test('token retrieval has a bounded timeout', () async {
      final service = Fan2030AiService(
        client: MockClient((_) async => http.Response(jsonEncode({'reply': 'unused'}), 200)),
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () => Completer<String?>().future,
        timeout: const Duration(milliseconds: 5),
      );
      await expectLater(
        service.ask(message: 'Hello', language: 'en'),
        throwsA(isA<Fan2030AiException>().having(
          (error) => error.message,
          'message',
          contains('timed out'),
        )),
      );
      service.dispose();
    });

    test('uses one overall deadline across token retrieval and HTTP request', () async {
      final service = Fan2030AiService(
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          return http.Response(jsonEncode({'reply': 'too late'}), 200);
        }),
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () async {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          return 'token';
        },
        timeout: const Duration(milliseconds: 40),
      );
      await expectLater(
        service.ask(message: 'Hello', language: 'en'),
        throwsA(isA<Fan2030AiException>()),
      );
      service.dispose();
    });

    test('converts request timeouts into safe errors', () async {
      final service = Fan2030AiService(
        client: MockClient((_) => Completer<http.Response>().future),
        endpoint: 'https://worker.example.test/api/chat',
        tokenProvider: () async => 'token',
        timeout: const Duration(milliseconds: 1),
      );
      await expectLater(service.ask(message: 'Hello', language: 'en'), throwsA(isA<Fan2030AiException>()));
      service.dispose();
    });
  });
}
