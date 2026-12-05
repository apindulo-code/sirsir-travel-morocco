import 'package:flutter/material.dart';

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
        icon: Icons.sports_soccer_rounded,
        title: _label(language, 'مركز المشجعين\n2030', 'Fan Hub\n2030', 'Espace fans\n2030', 'Zona fans\n2030'),
        color: const Color(0xFFE51D3D),
        onTap: onFanHub,
      ),
      _HomeServiceItem(
        icon: Icons.map_rounded,
        title: _label(language, 'الوجهات\nالسياحية', 'Destinations', 'Destinations', 'Destinos'),
        color: const Color(0xFF24A64A),
        onTap: onDiscover,
      ),
      _HomeServiceItem(
        icon: Icons.bed_rounded,
        title: _label(language, 'الحجوزات\nوالفنادق', 'Bookings\n& hotels', 'Réservations\n& hôtels', 'Reservas\ny hoteles'),
        color: const Color(0xFF168FE0),
        onTap: onBookings,
      ),
      _HomeServiceItem(
        icon: Icons.directions_bus_rounded,
        title: _label(language, 'النقل\nوالمواصلات', 'Transport', 'Transport', 'Transporte'),
        color: const Color(0xFFFF9918),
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
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: columns == 2 ? 1.42 : 1.05,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final item in items) _ServiceTile(item: item),
            ],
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
      color: item.color,
      borderRadius: BorderRadius.circular(20),
      elevation: 3,
      shadowColor: item.color.withValues(alpha: 0.24),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: Colors.white, size: 34),
              const SizedBox(height: 10),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeServiceItem {
  const _HomeServiceItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
}

class Fan2030PromoBanner extends StatelessWidget {
  const Fan2030PromoBanner({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final isArabic = language == 'ar';
    final title = HomeServiceGrid._label(
      language,
      'كأس العالم 2030',
      'World Cup 2030',
      'Coupe du monde 2030',
      'Mundial 2030',
    );
    final subtitle = HomeServiceGrid._label(
      language,
      'المغرب، إسبانيا، البرتغال',
      'Morocco, Spain, Portugal',
      'Maroc, Espagne, Portugal',
      'Marruecos, España, Portugal',
    );
    final action = HomeServiceGrid._label(
      language,
      'اكتشف المزيد',
      'Explore',
      'Découvrir',
      'Descubrir',
    );

    return Material(
      color: const Color(0xFF102B50),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 116),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF102B50), Color(0xFF174A75), Color(0xFF087A4B)],
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            children: [
              const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD36A), size: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: isArabic ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFFE51D3D), borderRadius: BorderRadius.circular(30)),
                      child: Text(action, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.stadium_rounded, color: Colors.white70, size: 48),
            ],
          ),
        ),
      ),
    );
  }
}
