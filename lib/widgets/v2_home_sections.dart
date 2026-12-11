import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'image_credit_info_button.dart';
import '../models/stadium.dart';

String _v2Label(String language, String ar, String en, String fr, String es) {
  switch (language) {
    case 'en': return en;
    case 'fr': return fr;
    case 'es': return es;
    default: return ar;
  }
}

class V2BrandHeader extends StatelessWidget {
  const V2BrandHeader({super.key});
  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _v2Label(language, '🇲🇦 سير سير تراب المغرب', '🇲🇦 SirSir Travel Morocco', '🇲🇦 SirSir Travel Maroc', '🇲🇦 SirSir Viajes Marruecos'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, height: 1.2, color: Color(0xFF123B35)),
          ),
          const SizedBox(height: 4),
          const Text('SIIR SIIR TRAVEL MOROCCO', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, letterSpacing: 2.1, fontWeight: FontWeight.w800, color: Color(0xFFB4233A))),
        ],
      ),
    );
  }
}

class V2SeaForestCarousel extends StatefulWidget {
  const V2SeaForestCarousel({super.key});
  @override
  State<V2SeaForestCarousel> createState() => _V2SeaForestCarouselState();
}

class _V2SeaForestCarouselState extends State<V2SeaForestCarousel> {
  static const _slides = [
    ('assets/images/destinations/chefchaouen.webp', 'شفشاون', 'Chefchaouen', 'Chefchaouen', 'Chefchaouen', 'جبال خضراء ومدينة زرقاء', 'Green mountains and the blue city', 'Montagnes vertes et ville bleue', 'Montañas verdes y ciudad azul'),
    ('assets/images/destinations/oued-laou.webp', 'وادي لاو', 'Oued Laou', 'Oued Laou', 'Oued Laou', 'البحر والغابة في شمال المغرب', 'Sea and forest in northern Morocco', 'Mer et forêt du nord marocain', 'Mar y bosque del norte de Marruecos'),
    ('assets/images/destinations/merzouga.jpg', 'مرزوكة', 'Merzouga', 'Merzouga', 'Merzouga', 'رحلة إلى كثبان الصحراء', 'A journey through the desert dunes', 'Voyage dans les dunes du désert', 'Un viaje por las dunas del desierto'),
  ];
  late final PageController _controller = PageController(initialPage: 10000);
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return SizedBox(
      height: 238,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: PageView.builder(
          controller: _controller,
          itemBuilder: (context, index) {
            final slide = _slides[index % _slides.length];
            return Stack(fit: StackFit.expand, children: [
              Image.asset(slide.$1, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF176A62))),
              const DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0x08000000), Color(0xD9000000)], stops: [0.35, 1]),
              )),
              PositionedDirectional(top: 10, end: 10, child: ImageCreditInfoButton(assetPath: slide.$1)),
              PositionedDirectional(start: 18, end: 18, bottom: 20, child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_v2Label(language, slide.$2, slide.$3, slide.$4, slide.$5),
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(_v2Label(language, slide.$6, slide.$7, slide.$8, slide.$9),
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              )),
            ]);
          },
        ),
      ),
    );
  }
}

class V2TransportPanorama extends StatelessWidget {
  const V2TransportPanorama({super.key, required this.onBookings, required this.onRoute});
  final VoidCallback onBookings;
  final VoidCallback onRoute;

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final entries = [
      (Icons.train_rounded, 'ONCF / TGV', 'القطار والقطار فائق السرعة', 'Train & high-speed rail', 'Train et grande vitesse', 'Tren y alta velocidad', 'https://www.oncf-voyages.ma/'),
      (Icons.tram_rounded, 'TRAMWAY', 'الترامواي', 'Tramway', 'Tramway', 'Tranvía', 'https://www.casatramway.ma/'),
      (Icons.flight_rounded, 'AIR', 'الرحلات الجوية', 'Flights', 'Vols', 'Vuelos', 'https://www.royalairmaroc.com/'),
      (Icons.directions_bus_rounded, 'CTM', 'الحافلات بين المدن', 'Intercity buses', 'Cars interurbains', 'Autobuses interurbanos', 'https://booking.ctm.ma/'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_v2Label(language, 'بانوراما النقل', 'Transport panorama', 'Panorama des transports', 'Panorama de transporte'),
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF14243A))),
      const SizedBox(height: 10),
      SizedBox(height: 116, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = entries[index];
          return SizedBox(width: 148, child: Material(
            color: const Color(0xFF123B55), borderRadius: BorderRadius.circular(18), clipBehavior: Clip.antiAlias,
            child: InkWell(onTap: () => _open(item.$7), child: Padding(
              padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(item.$1, color: const Color(0xFFFFD36A), size: 27),
                  const SizedBox(height: 7),
                  Text(item.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                  Text(_v2Label(language, item.$3, item.$4, item.$5, item.$6),
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 10)),
                ]),
            )),
          ));
        },
      )),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: onBookings, icon: const Icon(Icons.confirmation_number_outlined),
          label: Text(_v2Label(language, 'حجوزاتي', 'My bookings', 'Mes réservations', 'Mis reservas')))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: onRoute, icon: const Icon(Icons.route_outlined),
          label: Text(_v2Label(language, 'خطط لمسارك', 'Plan a route', 'Planifier un trajet', 'Planificar ruta')))),
      ]),
    ]);
  }
}

class V2WorldCupCard extends StatelessWidget {
  const V2WorldCupCard({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Material(
      color: const Color(0xFF102B50), borderRadius: BorderRadius.circular(22), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Stack(children: [
        Positioned.fill(child: Image.asset('assets/images/destinations/tangier.webp', fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF102B50)))),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
            colors: [Color(0xF0102038), Color(0xB0102038), Color(0x55102038)])))),
        const PositionedDirectional(top: 8, end: 8, child: ImageCreditInfoButton(assetPath: 'assets/images/destinations/tangier.webp')),
        Padding(padding: const EdgeInsets.all(18), child: Row(children: [
          const Icon(Icons.stadium_rounded, color: Color(0xFFFFD36A), size: 48),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_v2Label(language, 'المغرب 2030 — عين الملاعب وتجربة مشجع', 'Morocco 2030 — Stadiums & Fan Experience', 'Maroc 2030 — Stades et expérience supporters', 'Marruecos 2030 — Estadios y experiencia aficionada'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 6),
            Text(_v2Label(language, 'دليل معلوماتي للملاعب والمدن والتنقل', 'An information guide to stadiums, cities and transport', 'Guide des stades, villes et transports', 'Guía informativa de estadios, ciudades y transporte'),
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 9),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(color: const Color(0x33FFD36A), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0x66FFD36A))),
                child: Text(_v2Label(language, 'رادار ${stadiums.length} ملاعب', '${stadiums.length}-stadium radar', 'Radar de ${stadiums.length} stades', 'Radar de ${stadiums.length} estadios'),
                  style: const TextStyle(color: Color(0xFFFFD36A), fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              Text(_v2Label(language, 'تفاصيل المدن والمواقع على الخريطة', 'City details and map locations', 'Détails des villes et emplacements', 'Detalles de ciudades y ubicaciones'),
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ]),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
        ])),
      ])),
    );
  }
}
