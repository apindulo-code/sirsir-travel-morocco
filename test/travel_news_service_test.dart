import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirsir_travel_morocco/services/travel_news_service.dart';

void main() {
  group('TravelNewsService', () {
    test('uses the expected Morocco RSS locale for supported languages', () async {
      final cases = <String, String>{
        'ar': 'ar',
        'fr': 'fr',
        'en': 'en',
        'es': 'es',
      };

      for (final entry in cases.entries) {
        Uri? requestedUri;
        final client = MockClient((request) async {
          requestedUri = request.url;
          return http.Response('<rss><channel/></rss>', 200);
        });

        await TravelNewsService(client: client).fetchLatest(
          language: entry.key,
        );

        expect(requestedUri!.host, 'news.google.com');
        expect(requestedUri!.path, '/rss/search');
        expect(requestedUri!.queryParameters['hl'], entry.value);
        expect(requestedUri!.queryParameters['gl'], 'MA');
        expect(
          requestedUri!.queryParameters['ceid'],
          'MA:${entry.value}',
        );
        client.close();
      }
    });

    test('falls back to Arabic for an unsupported language', () async {
      Uri? requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response('<rss><channel/></rss>', 200);
      });

      await TravelNewsService(client: client).fetchLatest(language: 'de');

      expect(requestedUri!.queryParameters['hl'], 'ar');
      expect(requestedUri!.queryParameters['q'], 'المغرب سياحة سفر نقل');
      client.close();
    });

    test('parses valid headlines and rejects incomplete or unsafe publisher URLs', () async {
      const rss = '''
        <rss><channel>
          <item>
            <title>  Morocco rail update  </title>
            <link>https://publisher.example/story</link>
            <source>Publisher</source>
          </item>
          <item><title>Missing link</title></item>
          <item><title>JavaScript URL</title><link>javascript:alert(1)</link></item>
          <item><title>Invalid scheme</title><link>httpx://publisher.example/story</link></item>
          <item><title>Relative HTTPS URL</title><link>https:publisher.example/story</link></item>
          <item><title>Missing host</title><link>https:///story</link></item>
          <item><title>Protocol-relative URL</title><link>//publisher.example/story</link></item>
          <item><title>   </title><link>https://publisher.example/blank</link></item>
          <item><link>https://publisher.example/no-title</link></item>
          <item>
            <title>Fallback source</title>
            <link>http://publisher.example/fallback</link>
          </item>
        </channel></rss>
      ''';
      final client = MockClient(
        (_) async => http.Response(rss, 200),
      );

      final items = await TravelNewsService(client: client).fetchLatest();

      expect(items, hasLength(2));
      expect(items.first.title, 'Morocco rail update');
      expect(items.first.url, 'https://publisher.example/story');
      expect(items.first.source, 'Publisher');
      expect(items.last.url, 'http://publisher.example/fallback');
      expect(items.last.source, 'Google News');
      client.close();
    });

    test('limits the returned feed to twelve headlines', () async {
      final entries = List.generate(
        15,
        (index) => '<item><title>Headline $index</title>'
            '<link>https://publisher.example/$index</link></item>',
      ).join();
      final client = MockClient(
        (_) async => http.Response('<rss><channel>$entries</channel></rss>', 200),
      );

      final items = await TravelNewsService(client: client).fetchLatest();

      expect(items, hasLength(12));
      expect(items.last.title, 'Headline 11');
      client.close();
    });

    test('reports non-200 HTTP responses', () async {
      final client = MockClient(
        (_) async => http.Response('unavailable', 503),
      );

      await expectLater(
        TravelNewsService(client: client).fetchLatest(),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('News feed returned HTTP 503'),
          ),
        ),
      );
      client.close();
    });
  });
}
