import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirsir_travel_morocco/services/ai_trip_planner_service.dart';

void main() {
  group('AiTripPlannerService', () {
    test('sends question and language to the configured backend', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.headers['Authorization'], 'Bearer test-token');
        expect(request.url.toString(), 'https://example.test/api/chat');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['message'], 'Plan a trip');
        expect(body['language'], 'en');
        return http.Response(
          jsonEncode({'reply': 'Here is a sample itinerary.'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service = AiTripPlannerService(
        client: client,
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'test-token',
      );

      expect(
        await service.ask(question: 'Plan a trip', language: 'en'),
        'Here is a sample itinerary.',
      );
      service.dispose();
    });


    test('includes the safe server request ID in backend errors', () async {
      final client = MockClient((_) async => http.Response(
            jsonEncode({'error': 'upstream_unavailable'}),
            502,
            headers: {'x-sirsir-request-id': '123e4567-e89b-12d3-a456-426614174000'},
          ));
      final service = AiTripPlannerService(
        client: client,
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'test-token',
      );

      await expectLater(
        service.ask(question: 'Plan a trip', language: 'ar'),
        throwsA(
          isA<AiTripPlannerException>().having(
            (error) => error.message,
            'message',
            contains('123e4567-e89b-12d3-a456-426614174000'),
          ),
        ),
      );
      service.dispose();
    });

    test('rejects an empty question', () async {
      final service = AiTripPlannerService(
        client: MockClient((_) async => http.Response('{}', 200)),
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'test-token',
      );

      await expectLater(
        service.ask(question: '   ', language: 'ar'),
        throwsA(isA<AiTripPlannerException>()),
      );
      service.dispose();
    });

    test('rejects a malformed backend endpoint', () async {
      // The production restriction is enforced by the service. This test
      // verifies that malformed endpoints are rejected in every build mode.
      final service = AiTripPlannerService(
        client: MockClient((_) async => http.Response('{}', 200)),
        endpoint: 'not-a-url',
        tokenProvider: () async => 'test-token',
      );

      await expectLater(
        service.ask(question: 'مرحبا', language: 'ar'),
        throwsA(isA<AiTripPlannerException>()),
      );
      service.dispose();
    });

    test('rejects oversized questions and requires a token provider', () async {
      final oversized = AiTripPlannerService(
        client: MockClient((_) async => http.Response('{}', 200)),
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'token',
      );
      await expectLater(
        oversized.ask(question: List<String>.filled(2001, 'x').join(), language: 'en'),
        throwsA(isA<AiTripPlannerException>().having((e) => e.message, 'message', contains('2,000'))),
      );
      oversized.dispose();

      var calls = 0;
      final noProvider = AiTripPlannerService(
        client: MockClient((_) async { calls++; return http.Response('{}', 200); }),
        endpoint: 'https://example.test/api/chat',
      );
      await expectLater(
        noProvider.ask(question: 'Hello', language: 'en'),
        throwsA(isA<AiTripPlannerException>()),
      );
      expect(calls, 0);
      noProvider.dispose();
    });

    test('handles token provider exceptions and missing or blank tokens', () async {
      final providers = <Future<String?> Function()>[
        () async => throw StateError('private token error'),
        () async => null,
        () async => '',
        () async => '   ',
      ];
      for (final provider in providers) {
        final service = AiTripPlannerService(
          client: MockClient((_) async => http.Response('{}', 200)),
          endpoint: 'https://example.test/api/chat',
          tokenProvider: provider,
        );
        await expectLater(
          service.ask(question: 'Hello', language: 'en'),
          throwsA(isA<AiTripPlannerException>()),
        );
        service.dispose();
      }
    });

    test('rejects insecure and credential-bearing endpoints', () async {
      for (final endpoint in <String>[
        'http://example.test/api/chat',
        'https://user:password@example.test/api/chat',
      ]) {
        final service = AiTripPlannerService(
          client: MockClient((_) async => http.Response('{}', 200)),
          endpoint: endpoint,
          tokenProvider: () async => 'token',
        );
        await expectLater(
          service.ask(question: 'Hello', language: 'en'),
          throwsA(isA<AiTripPlannerException>()),
        );
        service.dispose();
      }
    });

    test('maps every allow-listed backend error without leaking provider details', () async {
      const codes = <String>[
        'authentication_service_unavailable', 'upstream_timeout',
        'upstream_unavailable', 'upstream_invalid_response',
        'unauthorized', 'rate_limited',
      ];
      for (final code in codes) {
        final service = AiTripPlannerService(
          client: MockClient((_) async => http.Response(
            jsonEncode({'error': code, 'provider_detail': 'must-not-leak'}), 503,
          )),
          endpoint: 'https://example.test/api/chat',
          tokenProvider: () async => 'token',
        );
        await expectLater(
          service.ask(question: 'Hello', language: 'en'),
          throwsA(isA<AiTripPlannerException>().having(
            (e) => e.message, 'message', isNot(contains('must-not-leak')),
          )),
        );
        service.dispose();
      }
    });

    test('uses status fallback for malformed error bodies and rejects unsafe request IDs', () async {
      final service = AiTripPlannerService(
        client: MockClient((_) async => http.Response(
          'not-json', 429, headers: {'x-sirsir-request-id': 'private-token'},
        )),
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'token',
      );
      await expectLater(
        service.ask(question: 'Hello', language: 'en'),
        throwsA(isA<AiTripPlannerException>().having(
          (e) => e.message, 'message',
          allOf(contains('busy'), isNot(contains('private-token'))),
        )),
      );
      service.dispose();
    });

    test('rejects malformed JSON, non-object payloads and blank replies', () async {
      for (final response in <http.Response>[
        http.Response('{invalid', 200),
        http.Response(jsonEncode(<String>['unexpected']), 200),
        http.Response(jsonEncode({'reply': '  '}), 200),
      ]) {
        final service = AiTripPlannerService(
          client: MockClient((_) async => response),
          endpoint: 'https://example.test/api/chat',
          tokenProvider: () async => 'token',
        );
        await expectLater(
          service.ask(question: 'Hello', language: 'en'),
          throwsA(isA<AiTripPlannerException>()),
        );
        service.dispose();
      }
    });

    test('converts request timeouts and transport failures into safe errors', () async {
      final timeoutService = AiTripPlannerService(
        client: MockClient((_) => Completer<http.Response>().future),
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'token',
        timeout: const Duration(milliseconds: 1),
      );
      await expectLater(
        timeoutService.ask(question: 'Hello', language: 'en'),
        throwsA(isA<AiTripPlannerException>()),
      );
      timeoutService.dispose();

      final transportService = AiTripPlannerService(
        client: MockClient((_) async => throw Exception('private socket details')),
        endpoint: 'https://example.test/api/chat',
        tokenProvider: () async => 'token',
      );
      await expectLater(
        transportService.ask(question: 'Hello', language: 'en'),
        throwsA(isA<AiTripPlannerException>().having(
          (e) => e.message, 'message', allOf(contains('Could not connect'), isNot(contains('private socket details'))),
        )),
      );
      transportService.dispose();
    });

  });
}
