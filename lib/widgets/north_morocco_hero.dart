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
                Image.asset(
                  'assets/images/destinations/chefchaouen.webp',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.expand(),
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
      nameAr: 'وادي لاو', nameEn: 'Oued Laou', nameFr: 'Oued Laou', nameEs: 'Oued Laou',
      detailAr: 'شاطئ هادئ وساحل متوسطي', detailEn: 'Quiet beach and Mediterranean coast',
      detailFr: 'Plage paisible et côte méditerranéenne', detailEs: 'Playa tranquila y costa mediterránea',
      assetPath: 'assets/images/destinations/oued-laou.webp',
      credit: 'Jodal rachid · CC BY-SA 4.0',
    ),
    _NorthernDestination(
      nameAr: 'الحسيمة', nameEn: 'Al Hoceima', nameFr: 'Al Hoceïma', nameEs: 'Alhucemas',
      detailAr: 'خلجان ومياه صافية', detailEn: 'Clear water and sheltered coves',
      detailFr: 'Eaux claires et criques abritées', detailEs: 'Aguas claras y calas protegidas',
      assetPath: 'assets/images/destinations/al-hoceima.webp',
      credit: 'Zouhir BALLAADICH · CC BY-SA 4.0',
    ),
    _NorthernDestination(
      nameAr: 'سطيحات', nameEn: 'Stehat', nameFr: 'Stehat', nameEs: 'Stehat',
      detailAr: 'شاطئ طبيعي بين الجبال', detailEn: 'A natural beach among the hills',
      detailFr: 'Une plage naturelle entre les collines', detailEs: 'Una playa natural entre colinas',
      assetPath: 'assets/images/destinations/stehat.webp',
      credit: 'Jodal rachid · CC BY-SA 4.0',
    ),
    _NorthernDestination(
      nameAr: 'شفشاون', nameEn: 'Chefchaouen', nameFr: 'Chefchaouen', nameEs: 'Chefchaouen',
      detailAr: 'المدينة الزرقاء في جبال الريف', detailEn: 'The blue city in the Rif Mountains',
      detailFr: 'La ville bleue dans les montagnes du Rif', detailEs: 'La ciudad azul en las montañas del Rif',
      assetPath: 'assets/images/destinations/chefchaouen.webp',
      credit: 'MarwanAndrew · CC BY-SA 4.0',
    ),
    _NorthernDestination(
      nameAr: 'طنجة', nameEn: 'Tangier', nameFr: 'Tanger', nameEs: 'Tánger',
      detailAr: 'إطلالة على مضيق جبل طارق', detailEn: 'Views across the Strait of Gibraltar',
      detailFr: 'Vue sur le détroit de Gibraltar', detailEs: 'Vistas al estrecho de Gibraltar',
      assetPath: 'assets/images/destinations/tangier.webp',
      credit: 'BilalKh · CC BY-SA 4.0',
    ),
    _NorthernDestination(
      nameAr: 'تطوان', nameEn: 'Tetouan', nameFr: 'Tétouan', nameEs: 'Tetuán',
      detailAr: 'مدينة عريقة عند سفوح الريف', detailEn: 'Historic city at the foot of the Rif',
      detailFr: 'Ville historique au pied du Rif', detailEs: 'Ciudad histórica al pie del Rif',
      assetPath: 'assets/images/destinations/tetouan.webp',
      credit: 'Walid El Ammouri · CC BY-SA 4.0',
    ),
    _NorthernDestination(
      nameAr: 'أصيلة', nameEn: 'Asilah', nameFr: 'Assilah', nameEs: 'Arcila',
      detailAr: 'مدينة ساحلية بأسوار تاريخية', detailEn: 'Coastal town with historic ramparts',
      detailFr: 'Ville côtière aux remparts historiques', detailEs: 'Pueblo costero con murallas históricas',
      assetPath: 'assets/images/destinations/asilah.webp',
      credit: 'RACHID BAYA · CC BY-SA 4.0',
    ),
  ];

  String _localized(String language, _NorthernDestination item) {
    switch (language) {
      case 'en': return item.nameEn;
      case 'fr': return item.nameFr;
      case 'es': return item.nameEs;
      default: return item.nameAr;
    }
  }

  String _detail(String language, _NorthernDestination item) {
    switch (language) {
      case 'en': return item.detailEn;
      case 'fr': return item.detailFr;
      case 'es': return item.detailEs;
      default: return item.detailAr;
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
                      Image.asset(
                        item.assetPath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF0B5967), Color(0xFF174B55), Color(0xFF1C6045)],
                            ),
                          ),
                          child: const Center(
                            child: Icon(Icons.landscape_rounded, color: Colors.white70, size: 48),
                          ),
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
                              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _detail(language, item),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item.credit,
                              style: const TextStyle(color: Colors.white70, fontSize: 8),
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
    required this.assetPath,
    required this.credit,
  });

  final String nameAr;
  final String nameEn;
  final String nameFr;
  final String nameEs;
  final String detailAr;
  final String detailEn;
  final String detailFr;
  final String detailEs;
  final String assetPath;
  final String credit;
}


/// Offline artwork for the northern Morocco hero. Uses vector painting only.
class _NorthMoroccoHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.width.isFinite || !size.height.isFinite) {
      return;
    }

    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0B5967),
          Color(0xFF167C83),
          Color(0xFF174B55),
          Color(0xFF1C6045),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final width = size.width;
    final height = size.height;
    final sunPaint = Paint()..color = const Color(0xFFFFD58A).withValues(alpha: 0.82);
    canvas.drawCircle(
      Offset(width * 0.76, height * 0.25),
      (width < height ? width : height) * 0.105,
      sunPaint,
    );

    final distantRidge = Path()
      ..moveTo(0, height * 0.66)
      ..quadraticBezierTo(width * 0.22, height * 0.38, width * 0.43, height * 0.62)
      ..quadraticBezierTo(width * 0.68, height * 0.34, width, height * 0.59)
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(
      distantRidge,
      Paint()..color = const Color(0xFF245B55).withValues(alpha: 0.9),
    );

    final foregroundRidge = Path()
      ..moveTo(0, height * 0.79)
      ..quadraticBezierTo(width * 0.2, height * 0.59, width * 0.42, height * 0.78)
      ..quadraticBezierTo(width * 0.72, height * 0.55, width, height * 0.75)
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(
      foregroundRidge,
      Paint()..color = const Color(0xFF123F43).withValues(alpha: 0.92),
    );

    final sea = Path()
      ..moveTo(0, height * 0.84)
      ..quadraticBezierTo(width * 0.28, height * 0.75, width * 0.52, height * 0.86)
      ..quadraticBezierTo(width * 0.78, height * 0.96, width, height * 0.83);
    canvas.drawPath(
      sea,
      Paint()
        ..color = const Color(0xFF8CCFC2).withValues(alpha: 0.58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (height * 0.012).clamp(1.0, 4.0),
    );

    final detailPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var index = 0; index < 4; index++) {
      final y = height * (0.12 + index * 0.055);
      final line = Path()
        ..moveTo(width * 0.06, y)
        ..quadraticBezierTo(width * 0.28, y - height * 0.035, width * 0.48, y);
      canvas.drawPath(line, detailPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _NorthMoroccoHeroPainter oldDelegate) => false;
}
