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
  });
}
