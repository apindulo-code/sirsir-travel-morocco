import 'package:flutter/material.dart';

class NorthMoroccoHero extends StatelessWidget {
  const NorthMoroccoHero({super.key});

  static const String _photoUrl =
      'https://commons.wikimedia.org/wiki/Special:FilePath/Stehat_beach_of_Northern_Morocco_on_the_Mediterranean_coasts_01.jpg?width=1400';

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
                Image.network(
                  _photoUrl,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF0D6670), Color(0xFF123B45), Color(0xFF183B2E)],
                        ),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0D6670), Color(0xFF123B45), Color(0xFF183B2E)],
                      ),
                    ),
                    child: const Center(
                      child: Icon(Icons.waves_rounded, color: Colors.white70, size: 76),
                    ),
                  ),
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
              'الصورة: شاطئ سطيحات، شمال المغرب · Jodal rachid · CC BY-SA 4.0',
              'Photo: Stehat coast, Northern Morocco · Jodal rachid · CC BY-SA 4.0',
              'Photo : côte de Stehat, nord du Maroc · Jodal rachid · CC BY-SA 4.0',
              'Foto: costa de Stehat, norte de Marruecos · Jodal rachid · CC BY-SA 4.0'),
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
      image:
          'https://commons.wikimedia.org/wiki/Special:FilePath/Oued_Laou_beach_in_Northern_Morocco_on_the_Mediterranean_coasts.jpg?width=900',
      credit: 'Jodal rachid · CC BY-SA 4.0',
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
      image:
          'https://commons.wikimedia.org/wiki/Special:FilePath/Al_Houceima%27s_Beach.jpg?width=900',
      credit: 'Zouhir BALLAADICH · CC BY-SA 4.0',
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
      image:
          'https://commons.wikimedia.org/wiki/Special:FilePath/Stehat_beach_of_Northern_Morocco_on_the_Mediterranean_coasts.jpg?width=900',
      credit: 'Jodal rachid · CC BY-SA 4.0',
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
                      Image.network(
                        item.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFF1D5A61),
                          child: const Icon(Icons.landscape_rounded, color: Colors.white70, size: 48),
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
    required this.image,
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
  final String image;
  final String credit;
}
