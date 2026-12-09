import 'package:flutter/material.dart';
import 'image_credit_info_button.dart';

/// Photo-led service entry points. All imagery is bundled locally so the
/// home screen remains complete when the device is offline.
class HomeServiceGrid extends StatelessWidget {
  const HomeServiceGrid({
    super.key,
    required this.onFanHub,
    required this.onDiscover,
    required this.onBookings,
    required this.onTransport,
  });

  final VoidCallback onFanHub;
  final VoidCallback onDiscover;
  final VoidCallback onBookings;
  final VoidCallback onTransport;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final isArabic = language == 'ar';
    final items = <_HomeServiceItem>[
      _HomeServiceItem(
        icon: Icons.emoji_events_rounded,
        title: _label(language, 'المغرب 2030', 'Morocco 2030', 'Maroc 2030', 'Marruecos 2030'),
        subtitle: _label(language, 'الملاعب وتجربة المشجع', 'Stadiums & fan guide', 'Stades et supporters', 'Estadios y aficionados'),
        image: 'assets/images/destinations/tangier.webp',
        tint: const Color(0xFF102B50),
        onTap: onFanHub,
      ),
      _HomeServiceItem(
        icon: Icons.explore_rounded,
        title: _label(language, 'اكتشف الوجهات', 'Explore destinations', 'Explorer les destinations', 'Explorar destinos'),
        subtitle: _label(language, 'مدن وطبيعة وتجارب', 'Cities, nature & experiences', 'Villes, nature et expériences', 'Ciudades, naturaleza y experiencias'),
        image: 'assets/images/destinations/chefchaouen.webp',
        tint: const Color(0xFF075B50),
        onTap: onDiscover,
      ),
      _HomeServiceItem(
        icon: Icons.confirmation_number_rounded,
        title: _label(language, 'التذاكر والحجوزات', 'Tickets & bookings', 'Billets et réservations', 'Billetes y reservas'),
        subtitle: _label(language, 'خطط لتنقلك وإقامتك', 'Plan your stay and travel', 'Préparez séjour et transport', 'Organiza tu estancia y viaje'),
        image: 'assets/images/destinations/al-hoceima.webp',
        tint: const Color(0xFF174B72),
        onTap: onBookings,
      ),
      _HomeServiceItem(
        icon: Icons.train_rounded,
        title: _label(language, 'النقل والطرق', 'Transport & roads', 'Transport et routes', 'Transporte y carreteras'),
        subtitle: _label(language, 'قطار وحافلات ومسارات', 'Trains, buses & routes', 'Trains, bus et itinéraires', 'Trenes, buses y rutas'),
        image: 'assets/images/destinations/tetouan.webp',
        tint: const Color(0xFF8A4B18),
        onTap: onTransport,
      ),
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 620 ? 4 : 2;
          return GridView.count(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: columns == 2 ? 1.34 : 1.08,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final item in items) _ServiceTile(item: item)],
          );
        },
      ),
    );
  }

  static String _label(String language, String ar, String en, String fr, String es) {
    switch (language) {
      case 'en': return en;
      case 'fr': return fr;
      case 'es': return es;
      default: return ar;
    }
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.item});
  final _HomeServiceItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: item.tint,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      child: InkWell(
        onTap: item.onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              item.image,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => ColoredBox(color: item.tint),
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: ImageCreditInfoButton(assetPath: item.image),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withValues(alpha: 0.06), Colors.black.withValues(alpha: 0.78)],
                  stops: const [0.12, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                    ),
                    child: Icon(item.icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.15, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 9.5, height: 1.2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeServiceItem {
  const _HomeServiceItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String image;
  final Color tint;
  final VoidCallback onTap;
}

class Fan2030PromoBanner extends StatelessWidget {
  const Fan2030PromoBanner({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final isArabic = language == 'ar';
    final title = HomeServiceGrid._label(language, 'المغرب في أفق 2030', 'Morocco towards 2030', 'Le Maroc vers 2030', 'Marruecos hacia 2030');
    final subtitle = HomeServiceGrid._label(language, 'الملاعب، المدن المستضيفة وشبكة التنقل', 'Stadiums, host cities and transport network', 'Stades, villes hôtes et réseau de transport', 'Estadios, ciudades anfitrionas y transporte');
    final action = HomeServiceGrid._label(language, 'اكتشف دليل 2030', 'Explore the 2030 guide', 'Voir le guide 2030', 'Ver la guía 2030');

    return Material(
      color: const Color(0xFF102B50),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/destinations/tangier.webp',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const PositionedDirectional(
              top: 8,
              end: 8,
              child: ImageCreditInfoButton(
                assetPath: 'assets/images/destinations/tangier.webp',
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 148),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: isArabic ? Alignment.centerRight : Alignment.centerLeft,
                  end: isArabic ? Alignment.centerLeft : Alignment.centerRight,
                  colors: [const Color(0xFF071D35).withValues(alpha: 0.96), const Color(0xFF071D35).withValues(alpha: 0.62), const Color(0xFF087A4B).withValues(alpha: 0.76)],
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              child: Row(
                textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                children: [
                  const Icon(Icons.stadium_rounded, color: Color(0xFFFFD36A), size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: isArabic ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 5),
                        Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.35)),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(color: const Color(0xFFE51D3D), borderRadius: BorderRadius.circular(30)),
                          child: Text(action, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
