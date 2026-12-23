import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class TravelNewsItem {
  const TravelNewsItem({
    required this.title,
    required this.url,
    required this.source,
  });

  final String title;
  final String url;
  final String source;
}

/// Reads headline metadata from Google News RSS and links readers to publishers.
/// The app never republishes full articles or treats headlines as official alerts.
class TravelNewsService {
  TravelNewsService({http.Client? client}) : _client = client;

  final http.Client? _client;

  Future<List<TravelNewsItem>> fetchLatest({String language = 'ar'}) async {
    final settings = switch (language) {
      'fr' => ('Maroc tourisme transport voyage', 'fr'),
      'en' => ('Morocco tourism travel transport', 'en'),
      'es' => ('Marruecos turismo viajes transporte', 'es'),
      _ => ('المغرب سياحة سفر نقل', 'ar'),
    };
    final locale = settings.$2;
    final uri = Uri.https('news.google.com', '/rss/search', {
      'q': settings.$1,
      'hl': locale,
      'gl': 'MA',
      'ceid': 'MA:$locale',
    });
    final request = _client?.get(uri) ?? http.get(uri);
    final response = await request.timeout(const Duration(seconds: 18));
    if (response.statusCode != 200) {
      throw Exception('News feed returned HTTP ${response.statusCode}');
    }

    final document = XmlDocument.parse(response.body);
    final items = <TravelNewsItem>[];
    for (final node in document.findAllElements('item').take(12)) {
      final title = node.getElement('title')?.innerText.trim() ?? '';
      final link = node.getElement('link')?.innerText.trim() ?? '';
      final source = node.getElement('source')?.innerText.trim() ?? 'Google News';
      final parsedLink = Uri.tryParse(link);
      final hasSafePublisherUrl = parsedLink != null &&
          (parsedLink.scheme == 'https' || parsedLink.scheme == 'http') &&
          parsedLink.host.isNotEmpty;
      if (title.isEmpty || !hasSafePublisherUrl) continue;
      items.add(TravelNewsItem(title: title, url: link, source: source));
    }
    return items;
  }
}
