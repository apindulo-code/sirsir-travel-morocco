import 'package:flutter/material.dart';

class NorthMoroccoHero extends StatelessWidget {
  const NorthMoroccoHero({super.key});

  String _copy(String language, String ar, String en, String fr, String es) {
    switch (language) {
      case 'en':
        return en;
      case 'fr':
        return fr;
      case 'es':
        return es;
      default:
        return ar;
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final isRtl = language == 'ar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: AspectRatio(
            aspectRatio: 1.18,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _NorthMoroccoHeroPainter(),
                  child: const SizedBox.expand(),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x08000000), Color(0x18000000), Color(0xD9000000)],
                      stops: [0, 0.42, 1],
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 16,
                  start: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.explore_rounded, size: 15, color: Color(0xFF0D6670)),
                        const SizedBox(width: 6),
                        Text(
                          _copy(language, 'اكتشف شمال المغرب', 'DISCOVER NORTHERN MOROCCO',
                              'DÉCOUVRIR LE NORD', 'DESCUBRE EL NORTE'),
                          style: const TextStyle(
                            color: Color(0xFF153C3C),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 20,
                  end: 20,
                  bottom: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _copy(language, 'حيث يلتقي البحر بالغابة',
                            'Where the sea meets the forest',
                            'Là où la mer rencontre la forêt',
                            'Donde el mar se encuentra con el bosque'),
                        textAlign: isRtl ? TextAlign.right : TextAlign.left,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          height: 1.18,
                          fontWeight: FontWeight.w800,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        _copy(language,
                            'سواحل المتوسط، جبال الريف، ووجهات لا تُنسى',
                            'Mediterranean coves, Rif mountains and hidden escapes',
                            'Criques méditerranéennes, Rif et escapades secrètes',
                            'Calas mediterráneas, montañas del Rif y rincones únicos'),
                        textAlign: isRtl ? TextAlign.right : TextAlign.left,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                        ),
                      ),
                      const SizedBox(height: 15),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _tag(Icons.water_rounded, _copy(language, 'البحر', 'Sea', 'Mer', 'Mar')),
                          _tag(Icons.forest_rounded, _copy(language, 'الغابة', 'Forest', 'Forêt', 'Bosque')),
                          _tag(Icons.landscape_rounded, _copy(language, 'الجبال', 'Mountains', 'Montagnes', 'Montañas')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _copy(language,
              'تصميم بصري داخلي مستوحى من طبيعة الشمال',
              'Original in-app artwork inspired by northern landscapes',
              'Illustration originale inspirée des paysages du Nord',
              'Ilustración original inspirada en los paisajes del norte'),
          textAlign: isRtl ? TextAlign.right : TextAlign.left,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 9,
              ),
        ),
      ],
    );
  }

  Widget _tag(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.19),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}


class NorthernDestinationsStrip extends StatelessWidget {
  const NorthernDestinationsStrip({super.key});

  static const _destinations = <_NorthernDestination>[
    _NorthernDestination(
      nameAr: 'وادي لاو',
      nameEn: 'Oued Laou',
      nameFr: 'Oued Laou',
      nameEs: 'Oued Laou',
      detailAr: 'شاطئ هادئ وساحل متوسطي',
      detailEn: 'Quiet beach and Mediterranean coast',
      detailFr: 'Plage paisible et côte méditerranéenne',
      detailEs: 'Playa tranquila y costa mediterránea',
    ),
    _NorthernDestination(
      nameAr: 'الحسيمة',
      nameEn: 'Al Hoceima',
      nameFr: 'Al Hoceïma',
      nameEs: 'Alhucemas',
      detailAr: 'خلجان ومياه صافية',
      detailEn: 'Clear water and sheltered coves',
      detailFr: 'Eaux claires et criques abritées',
      detailEs: 'Aguas claras y calas protegidas',
    ),
    _NorthernDestination(
      nameAr: 'سطيحات',
      nameEn: 'Stehat',
      nameFr: 'Stehat',
      nameEs: 'Stehat',
      detailAr: 'شاطئ طبيعي بين الجبال',
      detailEn: 'A natural beach among the hills',
      detailFr: 'Une plage naturelle entre les collines',
      detailEs: 'Una playa natural entre colinas',
    ),
  ];

  String _localized(String language, _NorthernDestination item) {
    switch (language) {
      case 'en':
        return item.nameEn;
      case 'fr':
        return item.nameFr;
      case 'es':
        return item.nameEs;
      default:
        return item.nameAr;
    }
  }

  String _detail(String language, _NorthernDestination item) {
    switch (language) {
      case 'en':
        return item.detailEn;
      case 'fr':
        return item.detailFr;
      case 'es':
        return item.detailEs;
      default:
        return item.detailAr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final isRtl = language == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Expanded(
              child: Text(
                language == 'ar'
                    ? 'وجهات من الشمال'
                    : language == 'fr'
                        ? 'Escapades du Nord'
                        : language == 'es'
                            ? 'Escapadas del norte'
                            : 'Northern escapes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF14243B),
                    ),
              ),
            ),
            Text(
              language == 'ar' ? 'البحر والطبيعة' : language == 'fr' ? 'Mer & nature' : language == 'es' ? 'Mar y naturaleza' : 'Sea & nature',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: const Color(0xFF087A4B),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 218,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            reverse: isRtl,
            itemCount: _destinations.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = _destinations[index];
              return SizedBox(
                width: 224,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0B5967), Color(0xFF174B55), Color(0xFF1C6045)],
                          ),
                        ),
                        child: const Center(
                          child: Icon(Icons.landscape_rounded, color: Colors.white70, size: 54),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xD9000000)],
                            stops: [0.35, 1],
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: 14,
                        end: 14,
                        bottom: 13,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _localized(language, item),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _detail(language, item),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NorthernDestination {
  const _NorthernDestination({
    required this.nameAr,
    required this.nameEn,
    required this.nameFr,
    required this.nameEs,
    required this.detailAr,
    required this.detailEn,
    required this.detailFr,
    required this.detailEs,
  });

  final String nameAr;
  final String nameEn;
  final String nameFr;
  final String nameEs;
  final String detailAr;
  final String detailEn;
  final String detailFr;
  final String detailEs;
}


class _NorthMoroccoHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0B5366), Color(0xFF137B78), Color(0xFF183F39)],
      ).createShader(bounds);
    canvas.drawRect(bounds, background);

    final sea = Path()
      ..moveTo(0, size.height * .47)
      ..cubicTo(size.width * .22, size.height * .38, size.width * .34, size.height * .57, size.width * .56, size.height * .48)
      ..cubicTo(size.width * .76, size.height * .39, size.width * .88, size.height * .49, size.width, size.height * .40)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(sea, Paint()..color = const Color(0xFF0A7D91).withValues(alpha: .72));

    final ridge = Path()
      ..moveTo(0, size.height * .62)
      ..lineTo(size.width * .20, size.height * .34)
      ..lineTo(size.width * .34, size.height * .48)
      ..lineTo(size.width * .52, size.height * .22)
      ..lineTo(size.width * .72, size.height * .50)
      ..lineTo(size.width * .86, size.height * .33)
      ..lineTo(size.width, size.height * .52)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(ridge, Paint()..color = const Color(0xFF1D674B).withValues(alpha: .92));

    final foam = Paint()
      ..color = Colors.white.withValues(alpha: .18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (.58 + i * .075);
      final wave = Path()
        ..moveTo(size.width * .05, y)
        ..quadraticBezierTo(size.width * .28, y - 13, size.width * .48, y)
        ..quadraticBezierTo(size.width * .72, y + 12, size.width * .95, y - 2);
      canvas.drawPath(wave, foam);
    }
  }

  @override
  bool shouldRepaint(covariant _NorthMoroccoHeroPainter oldDelegate) => false;
}
