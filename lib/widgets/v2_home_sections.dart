import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'image_credit_info_button.dart';
import '../data/tourist_places_data.dart';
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
  const V2BrandHeader({super.key, this.title});
  final String? title;
  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title ?? _v2Label(language, 'سير سير للسياحة في المغرب', 'SirSir Travel Morocco', 'SirSir Voyage Maroc', 'SirSir Viajes Marruecos'),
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
  late final PageController _controller;
  Timer? _autoAdvance;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _autoAdvance = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || touristPlaces.isEmpty || !_controller.hasClients) return;
      final next = (_activeIndex + 1) % touristPlaces.length;
      _controller.animateToPage(next,
        duration: const Duration(milliseconds: 550), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _autoAdvance?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 238, child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: PageView.builder(
          key: const ValueKey('home_destination_carousel'),
          controller: _controller,
          itemCount: touristPlaces.length,
          onPageChanged: (index) => setState(() => _activeIndex = index),
          itemBuilder: (context, index) {
            final place = touristPlaces[index];
            final asset = place.imageAsset;
            return Stack(fit: StackFit.expand, children: [
              if (asset != null)
                Image.asset(asset, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF176A62)))
              else
                const ColoredBox(color: Color(0xFF176A62)),
              const DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0x10000000), Color(0xE6000000)], stops: [0.25, 1]),
              )),
              if (asset != null)
                PositionedDirectional(top: 10, end: 10, child: ImageCreditInfoButton(assetPath: asset)),
              PositionedDirectional(start: 18, end: 18, bottom: 18, child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(place.city, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(place.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              )),
            ]);
          },
        ),
      )),
      const SizedBox(height: 11),
      Row(mainAxisAlignment: MainAxisAlignment.center,
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        children: List.generate(touristPlaces.length, (index) {
          final selected = index == _activeIndex;
          return Padding(padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Semantics(button: true, selected: selected,
              label: '${_v2Label(language, 'الوجهة', 'Destination', 'Destination', 'Destino')} ${index + 1}',
              child: InkWell(borderRadius: BorderRadius.circular(20),
                onTap: () => _controller.animateToPage(index,
                  duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
                child: AnimatedContainer(duration: const Duration(milliseconds: 220),
                  width: selected ? 23 : 8, height: 8,
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFB4233A) : const Color(0xFFB8C5C2),
                    borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
          );
        }),
      ),
    ]);
  }
}

class RotatingRedNeonBorder extends StatefulWidget {
  const RotatingRedNeonBorder({super.key, required this.child, this.radius = 18});
  final Widget child;
  final double radius;

  @override
  State<RotatingRedNeonBorder> createState() => _RotatingRedNeonBorderState();
}

class _RotatingRedNeonBorderState extends State<RotatingRedNeonBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
  )..repeat();

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _rotation,
      builder: (context, child) => ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: CustomPaint(
          painter: _RotatingRedNeonBorderPainter(_rotation.value),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: child,
          ),
        ),
      ),
      child: widget.child,
    );
  }
}

class _RotatingRedNeonBorderPainter extends CustomPainter {
  const _RotatingRedNeonBorderPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final borderRect = rect.deflate(1.6);
    final rrect = RRect.fromRectAndRadius(borderRect, const Radius.circular(16));
    final shader = SweepGradient(
      colors: [Colors.red, Colors.transparent, Colors.red],
      transform: GradientRotation(progress * 2 * 3.141592653589793),
    ).createShader(rect);
    final glow = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawRRect(rrect, glow);
    final crisp = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawRRect(rrect, crisp);
  }

  @override
  bool shouldRepaint(covariant _RotatingRedNeonBorderPainter oldDelegate) =>
      oldDelegate.progress != progress;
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
      (Icons.train_rounded, 'ONCF / TGV', 'القطار والقطار فائق السرعة', 'Train & high-speed rail', 'Train et grande vitesse', 'Tren y alta velocidad', 'https://www.oncf-voyages.ma/', 'assets/images/destinations/tgv.jpg'),
      (Icons.tram_rounded, 'TRAMWAY', 'الترامواي', 'Tramway', 'Tramway', 'Tranvía', 'https://www.casatramway.ma/', 'assets/images/destinations/tramway.jpg'),
      (Icons.flight_rounded, 'RAM', 'الرحلات الجوية', 'Flights', 'Vols', 'Vuelos', 'https://www.royalairmaroc.com/', 'assets/images/destinations/airplane.jpg'),
      (Icons.directions_bus_rounded, 'CTM', 'الحافلات بين المدن', 'Intercity buses', 'Cars interurbains', 'Autobuses interurbanos', 'https://booking.ctm.ma/', null),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_v2Label(language, 'بانوراما النقل', 'Transport panorama', 'Panorama des transports', 'Panorama de transporte'),
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF14243A))),
      const SizedBox(height: 10),
      SizedBox(height: 136, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = entries[index];
          final isOfficialBookingGate = item.$2 == 'ONCF / TGV' || item.$2 == 'CTM' || item.$2 == 'RAM';
          final card = _TransportPanoramaCard(
            onTap: () => _open(item.$7),
            child: Stack(children: [
              if (item.$2 == 'CTM')
                Positioned.fill(child: Row(children: [
                  Expanded(child: Image.asset('assets/images/destinations/ctm_bus_front.jpg', fit: BoxFit.cover)),
                  Expanded(child: Image.asset('assets/images/destinations/ctm_bus_rear.jpg', fit: BoxFit.cover)),
                ])),
              if (item.$2 != 'CTM' && item.$8 != null)
                Positioned.fill(child: Image.asset(item.$8!, fit: BoxFit.cover)),
              if (item.$2 != 'CTM' && item.$8 == null)
                const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF153C56), Color(0xFF087E78), Color(0xFF17243A)]),
                ))),
              const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0xD9001424)]),
              ))),
              Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(item.$1, color: const Color(0xFFFFD36A), size: 27),
                  const SizedBox(height: 7),
                  Text(item.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                  Text(_v2Label(language, item.$3, item.$4, item.$5, item.$6),
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 10)),
                ])),
            ]),
          );
          return isOfficialBookingGate
              ? RotatingRedNeonBorder(child: card)
              : card;
        },
      )),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _PulseBookingsButton(
          language: language,
          onPressed: onBookings,
        )),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: onRoute, icon: const Icon(Icons.route_outlined),
          label: Text(_v2Label(language, 'خطط لمسارك', 'Plan a route', 'Planifier un trajet', 'Planificar ruta')))),
      ]),
    ]);
  }
}

class _PulseBookingsButton extends StatefulWidget {
  const _PulseBookingsButton({required this.language, required this.onPressed});
  final String language;
  final VoidCallback onPressed;

  @override
  State<_PulseBookingsButton> createState() => _PulseBookingsButtonState();
}

class _PulseBookingsButtonState extends State<_PulseBookingsButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
  late final Animation<double> _scale = Tween<double>(begin: 1.0, end: 1.04).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final phase = _pulse.value;
        return ScaleTransition(
          scale: _scale,
          child: RotatingRedNeonBorder(child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [
              BoxShadow(color: const Color(0xFF00C987).withValues(alpha: .42 + phase * .38), blurRadius: 18 + phase * 16, spreadRadius: 3 + phase * 4),
              BoxShadow(color: const Color(0xFFFFD45E).withValues(alpha: .30 + phase * .34), blurRadius: 13 + phase * 13, spreadRadius: 1 + phase * 3),
            ]),
            child: child,
          )),
        );
      },
      child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087E78), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12)),
        onPressed: widget.onPressed,
        icon: const Icon(Icons.confirmation_number_outlined),
        label: Text(_v2Label(widget.language, 'حجوزاتي', 'My bookings', 'Mes réservations', 'Mis reservas')),
      ),
    );
  }
}

class _TransportPanoramaCard extends StatefulWidget {
  const _TransportPanoramaCard({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_TransportPanoramaCard> createState() => _TransportPanoramaCardState();
}

class _TransportPanoramaCardState extends State<_TransportPanoramaCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 148,
      child: Material(
        color: const Color(0xFF123B55),
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Stack(children: [
            Positioned.fill(child: widget.child),
            AnimatedBuilder(
              animation: _shimmer,
              builder: (context, _) => Positioned.fill(
                child: IgnorePointer(
                  child: Align(
                    alignment: Alignment(-1.5 + (_shimmer.value * 3), 0),
                    child: FractionallySizedBox(
                      widthFactor: .38,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: .16),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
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
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF102B50), Color(0xFF174E60), Color(0xFF7B263A)])))),
        Padding(padding: const EdgeInsets.all(18), child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 108, height: 112,
              child: Row(children: [
                Expanded(child: Column(children: [
                  Expanded(child: Image.asset('assets/images/destinations/stadium_tanger.jpg', fit: BoxFit.cover, width: double.infinity)),
                  const SizedBox(height: 2),
                  Expanded(child: Image.asset('assets/images/destinations/stadium_tanger_outside.jpg', fit: BoxFit.cover, width: double.infinity)),
                ])),
                const SizedBox(width: 2),
                Expanded(child: Column(children: [
                  Expanded(child: Image.asset('assets/images/destinations/stadium_marrakech.jpg', fit: BoxFit.cover, width: double.infinity)),
                  const SizedBox(height: 2),
                  Expanded(child: Image.asset('assets/images/destinations/stadium_moulay_abdellah_rabat.jpg', fit: BoxFit.cover, width: double.infinity)),
                ])),
                const SizedBox(width: 2),
                Expanded(child: Column(children: [
                  Expanded(child: Image.asset('assets/images/destinations/stadium_adrar_agadir.jpg', fit: BoxFit.cover, width: double.infinity)),
                  const SizedBox(height: 2),
                  Expanded(child: Image.asset('assets/images/destinations/stadium_fes.jpg', fit: BoxFit.cover, width: double.infinity)),
                ])),
              ]),
            ),
          ),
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
