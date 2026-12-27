import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'route_planner_screen.dart';
import '../models/stadium.dart';

/// Local-first information hub for visitors and football supporters.
/// It deliberately has no AI, API key, Remote Config, or backend dependency.
class Fan2030HubScreen extends StatelessWidget {
  const Fan2030HubScreen({super.key, this.language = 'ar'});

  final String language;

  String _t(String ar, String en, String fr, String es) {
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

  static const List<_Phrase> _phrases = [
    _Phrase('السلام عليكم', 'مرحباً', 'Hello / Peace be upon you', 'Bonjour', 'Hola'),
    _Phrase('شكراً بزاف', 'شكراً جزيلاً', 'Thank you very much', 'Merci beaucoup', 'Muchas gracias'),
    _Phrase('عافاك', 'من فضلك / عذراً', 'Please / Excuse me', 'S’il vous plaît / Excusez-moi', 'Por favor / Disculpe'),
    _Phrase('فين كاين الملعب؟', 'أين يوجد الملعب؟', 'Where is the stadium?', 'Où se trouve le stade ?', '¿Dónde está el estadio?'),
    _Phrase('فين كاينة محطة القطار؟', 'أين توجد محطة القطار؟', 'Where is the train station?', 'Où se trouve la gare ?', '¿Dónde está la estación de tren?'),
    _Phrase('بغيت طاكسي', 'أحتاج إلى سيارة أجرة', 'I need a taxi', 'Je voudrais un taxi', 'Necesito un taxi'),
    _Phrase('شحال الثمن؟', 'كم السعر؟', 'How much does it cost?', 'Combien ça coûte ?', '¿Cuánto cuesta?'),
    _Phrase('عاونوني من فضلكم', 'ساعدوني من فضلكم', 'Please help me', 'Aidez-moi, s’il vous plaît', 'Ayúdenme, por favor'),
  ];

  String _stadiumName(Stadium stadium) {
    const names = <String, Map<String, String>>{
      'ملعب الحسن الثاني الكبير': {
        'en': 'Grand Stade Hassan II',
        'fr': 'Grand Stade Hassan II',
        'es': 'Gran Estadio Hassan II',
      },
      'ملعب الأمير مولاي عبد الله': {
        'en': 'Prince Moulay Abdellah Stadium',
        'fr': 'Stade du Prince Moulay Abdellah',
        'es': 'Estadio Príncipe Moulay Abdellah',
      },
      'الملعب الكبير لمراكش': {
        'en': 'Marrakech Grand Stadium',
        'fr': 'Grand Stade de Marrakech',
        'es': 'Gran Estadio de Marrakech',
      },
      'الملعب الكبير لطنجة': {
        'en': 'Tangier Grand Stadium',
        'fr': 'Grand Stade de Tanger',
        'es': 'Gran Estadio de Tánger',
      },
      'الملعب الكبير لأكادير': {
        'en': 'Agadir Grand Stadium',
        'fr': 'Grand Stade d’Agadir',
        'es': 'Gran Estadio de Agadir',
      },
      'المركب الرياضي بفاس': {
        'en': 'Fez Sports Complex',
        'fr': 'Complexe sportif de Fès',
        'es': 'Complejo deportivo de Fez',
      },
    };
    return names[stadium.name]?[language] ?? stadium.name;
  }

  String _statusName(Stadium stadium) {
    if (stadium.status == 'candidate') {
      return _t(
        'مرشح ضمن برنامج SONARGES',
        'Candidate in the SONARGES programme',
        'Candidat au programme SONARGES',
        'Candidato al programa SONARGES',
      );
    }
    return stadium.status;
  }

  String _cityName(Stadium stadium) {
    const names = <String, Map<String, String>>{
      'بن سليمان': {'en': 'Ben Slimane', 'fr': 'Benslimane', 'es': 'Ben Slimane'},
      'طنجة': {'en': 'Tangier', 'fr': 'Tanger', 'es': 'Tánger'},
      'الدار البيضاء': {'en': 'Casablanca', 'fr': 'Casablanca', 'es': 'Casablanca'},
      'الرباط': {'en': 'Rabat', 'fr': 'Rabat', 'es': 'Rabat'},
      'مراكش': {'en': 'Marrakech', 'fr': 'Marrakech', 'es': 'Marrakech'},
      'أكادير': {'en': 'Agadir', 'fr': 'Agadir', 'es': 'Agadir'},
      'فاس': {'en': 'Fez', 'fr': 'Fès', 'es': 'Fez'},
    };
    return names[stadium.city]?[language] ?? stadium.city;
  }

  List<String> _stadiumPhotos(Stadium stadium) {
    if (stadium.city == 'طنجة') {
      return const [
        'assets/images/destinations/stadium_tanger.jpg',
        'assets/images/destinations/stadium_tanger_outside.jpg',
      ];
    }
    if (stadium.city == 'مراكش') {
      return const ['assets/images/destinations/stadium_marrakech.jpg'];
    }
    if (stadium.city == 'الرباط') {
      return const ['assets/images/destinations/stadium_moulay_abdellah_rabat.jpg'];
    }
    if (stadium.city == 'أكادير') {
      return const ['assets/images/destinations/stadium_adrar_agadir.jpg'];
    }
    if (stadium.city == 'فاس') {
      return const ['assets/images/destinations/stadium_fes.jpg'];
    }
    // No Hassan II Stadium image is included by design.
    return const [];
  }

  Widget _stadiumLeading(Stadium stadium, Color red) {
    final photos = _stadiumPhotos(stadium);
    if (photos.isEmpty) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF102B50), Color(0xFF176A72), Color(0xFF7B263A)],
          ),
        ),
        child: Icon(Icons.stadium_outlined, color: Colors.white.withValues(alpha: .9)),
      );
    }
    return SizedBox(
      width: 56,
      height: 56,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Row(children: [
          for (final asset in photos)
            Expanded(child: Image.asset(
              asset,
              width: double.infinity,
              height: 56,
              fit: BoxFit.cover,
            )),
        ]),
      ),
    );
  }

  String _phraseMeaning(_Phrase phrase) {
    switch (language) {
      case 'en':
        return phrase.en;
      case 'fr':
        return phrase.fr;
      case 'es':
        return phrase.es;
      default:
        return phrase.arMeaning;
    }
  }

  Future<void> _openMap(BuildContext context, Stadium stadium) async {
    final query = Uri.encodeComponent('${stadium.name} ${stadium.city} Morocco');
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      // Treat platform launch failures like a false result and show safe feedback.
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t(
            'تعذر فتح الخريطة. تحقق من اتصال الإنترنت.',
            'Could not open the map. Check your internet connection.',
            'Impossible d’ouvrir la carte. Vérifiez votre connexion.',
            'No se pudo abrir el mapa. Comprueba tu conexión.',
          )),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    const red = Color(0xFFC6283D);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t('مركز المشجعين والزوار 2030', 'Fan & Visitor Hub 2030', 'Espace supporters et visiteurs 2030', 'Centro de aficionados y visitantes 2030')),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: const Icon(Icons.stadium_outlined), text: _t('الملاعب', 'Stadiums', 'Stades', 'Estadios')),
              Tab(icon: const Icon(Icons.translate), text: _t('عبارات مفيدة', 'Useful phrases', 'Expressions utiles', 'Frases útiles')),
              Tab(icon: const Icon(Icons.directions_transit), text: _t('التنقل', 'Getting around', 'Se déplacer', 'Cómo desplazarse')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildStadiums(context, navy, red),
            _buildPhrasebook(navy, red),
            _buildTravelTools(context, navy, red),
          ],
        ),
      ),
    );
  }

  Widget _buildStadiums(BuildContext context, Color navy, Color red) {
    return SingleChildScrollView(
      key: const ValueKey('stadiums_scroll_view'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        _hero(
          navy,
          red,
          Icons.sports_soccer,
          _t('المغرب يرحّب بك', 'Welcome to Morocco', 'Bienvenue au Maroc', 'Marruecos te da la bienvenida'),
          _t(
            'دليل عملي للمشجع والزائر: اكتشف المدن والملاعب وخطط تنقلك بسهولة.',
            'A practical guide for supporters and visitors: explore cities, stadiums and travel options.',
            'Un guide pratique pour les supporters et visiteurs : découvrez les villes, les stades et les moyens de transport.',
            'Una guía práctica para aficionados y visitantes: descubre ciudades, estadios y opciones de transporte.',
          ),
        ),
        const SizedBox(height: 12),
        _notice(
          _t(
            'ملاحظة مهمة: هذه معلومات تعريفية وليست إعلاناً عن الملاعب المستضيفة النهائية أو جدول المباريات أو توفر التذاكر. تحقق دائماً من المصادر الرسمية قبل السفر.',
            'Important: this is general information, not confirmation of final host venues, match schedules or ticket availability. Check official sources before travelling.',
            'Important : ces informations sont indicatives et ne confirment ni les stades hôtes définitifs, ni le calendrier des matchs, ni la disponibilité des billets. Vérifiez les sources officielles avant votre voyage.',
            'Importante: esta información es orientativa y no confirma sedes definitivas, calendarios ni disponibilidad de entradas. Consulta las fuentes oficiales antes de viajar.',
          ),
        ),
        const SizedBox(height: 8),
        ...stadiums.map((stadium) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: _stadiumLeading(stadium, red),
                title: Text(_stadiumName(stadium), key: ValueKey('stadium-name-${stadium.name}'), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${_cityName(stadium)} • ${_statusName(stadium)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _showStadiumDetails(context, stadium, navy, red),
                trailing: IconButton(
                  tooltip: _t('افتح الخريطة', 'Open map', 'Ouvrir la carte', 'Abrir mapa'),
                  icon: Icon(Icons.map_outlined, color: navy),
                  onPressed: () => _openMap(context, stadium),
                ),
              ),
            )),
      ],
      ),
    );
  }
  Future<void> _showStadiumDetails(
    BuildContext context,
    Stadium stadium,
    Color navy,
    Color red,
  ) async {
    final status = stadium.status == 'candidate'
        ? _t('مرشح ضمن برنامج SONARGES', 'Candidate in the SONARGES programme', 'Candidat au programme SONARGES', 'Candidato al programa SONARGES')
        : stadium.status;
    final photos = _stadiumPhotos(stadium);
    final operational = switch (stadium.operationalStatus) {
      'ready' => _t('جاهز', 'Ready', 'Prêt', 'Listo'),
      'operational' => _t('قيد التشغيل', 'Operational', 'En service', 'En funcionamiento'),
      'under_construction' => _t('قيد الإنشاء', 'Under construction', 'En construction', 'En construcción'),
      'renovation' => _t('قيد التجديد', 'Under renovation', 'En rénovation', 'En renovación'),
      'planned' => _t('مخطط', 'Planned', 'Planifié', 'Planificado'),
      _ => _t('قيد التحقق', 'Verification pending', 'À vérifier', 'Pendiente de verificación'),
    };
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_stadiumName(stadium)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 148,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF102B50), Color(0xFF176A72), Color(0xFF7B263A)],
                    ),
                  ),
                  child: photos.isEmpty
                      ? Stack(fit: StackFit.expand, children: [
                          Positioned(
                            right: 18, bottom: 12,
                            child: Icon(Icons.stadium_rounded, size: 104, color: Colors.white.withValues(alpha: .16)),
                          ),
                          Center(child: Text(
                            _t('لا تتوفر صورة معتمدة لهذا الملعب حالياً', 'No verified photo is available for this stadium yet', 'Aucune photo vérifiée disponible pour ce stade', 'Aún no hay una foto verificada de este estadio'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                          )),
                        ])
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Row(children: [
                            for (final asset in photos)
                              Expanded(child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 1),
                                child: Image.asset(asset, width: double.infinity, height: 148, fit: BoxFit.cover),
                              )),
                          ]),
                        ),
                ),
                Text('${_t('المدينة', 'City', 'Ville', 'Ciudad')}: ${_cityName(stadium)}'),
                const SizedBox(height: 8),
                Text('${_t('حالة الترشيح', 'Programme status', 'Statut du programme', 'Estado del programa')}: $status'),
                const SizedBox(height: 8),
                Text('${_t('الحالة التشغيلية', 'Operational status', 'État opérationnel', 'Estado operativo')}: $operational'),
                const SizedBox(height: 8),
                Text('${_t('السعة', 'Capacity', 'Capacité', 'Capacidad')}: ${stadium.capacity}'),
                if (stadium.targetCapacity != null) ...[
                  const SizedBox(height: 8),
                  Text('${_t('السعة المستهدفة', 'Target capacity', 'Capacité cible', 'Capacidad prevista')}: ${stadium.targetCapacity}'),
                ],
                const SizedBox(height: 8),
                Text(stadium.description),
                if (stadium.lastVerified != null) ...[
                  const SizedBox(height: 8),
                  Text('${_t('آخر تحقق', 'Last verified', 'Dernière vérification', 'Última verificación')}: ${stadium.lastVerified!.toIso8601String().split('T').first}'),
                ],
                const SizedBox(height: 12),
                Text(
                  _t(
                    'هذه بيانات تعريفية لمشاريع مرشحة ضمن برنامج التأهيل، وليست تأكيداً لتخصيص مباريات FIFA.',
                    'This is informational data about candidate upgrade projects, not confirmation of FIFA match allocation.',
                    'Ces informations concernent des projets candidats à la mise à niveau et ne confirment aucune attribution de match FIFA.',
                    'Estos datos describen proyectos candidatos a modernización y no confirman asignaciones de partidos FIFA.',
                  ),
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                ),
                ],
            ),
          ),
        ),
        actions: [
          if (stadium.sourceUrl != null)
            TextButton(
              onPressed: () async {
                final uri = Uri.tryParse(stadium.sourceUrl!);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: Text(_t('المصدر', 'Source', 'Source', 'Fuente')),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_t('إغلاق', 'Close', 'Fermer', 'Cerrar')),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _openMap(context, stadium);
            },
            icon: const Icon(Icons.map_outlined),
            label: Text(_t('افتح الموقع', 'Open location', 'Voir le lieu', 'Abrir ubicación')),
            style: FilledButton.styleFrom(backgroundColor: red),
          ),
        ],
      ),
    );
  }

  Widget _buildPhrasebook(Color navy, Color red) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _hero(
          navy,
          red,
          Icons.record_voice_over_outlined,
          _t('تواصل بسهولة', 'Make yourself understood', 'Faites-vous comprendre', 'Hazte entender'),
          _t(
            'عبارات دارجة مغربية أساسية مع معناها بلغتك. تعمل هذه القائمة دون اتصال بالإنترنت.',
            'Essential Moroccan Darija phrases with their meaning in your language. This phrasebook works offline.',
            'Des expressions essentielles en darija marocaine avec leur traduction. Ce guide fonctionne hors ligne.',
            'Expresiones esenciales en darija marroquí con su significado. Esta guía funciona sin conexión.',
          ),
        ),
        const SizedBox(height: 12),
        ..._phrases.map((phrase) => Card(
              margin: const EdgeInsets.only(bottom: 9),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(phrase.darija, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
                    const SizedBox(height: 5),
                    Text(_phraseMeaning(phrase), style: TextStyle(color: Colors.grey.shade800)),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 4),
        Text(
          _t('العبارات إرشادية وقد تختلف طريقة التعبير حسب المنطقة والسياق.', 'Phrases are approximate; wording can vary by region and context.', 'Les expressions sont indicatives et peuvent varier selon la région et le contexte.', 'Las expresiones son orientativas y pueden variar según la región y el contexto.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTravelTools(BuildContext context, Color navy, Color red) {
    return ListView(
      key: const ValueKey('fan_hub_travel_tools_list'),
      padding: const EdgeInsets.all(16),
      children: [
        _hero(
          navy,
          red,
          Icons.route_outlined,
          _t('تنقّل بثقة', 'Travel with confidence', 'Voyagez en toute confiance', 'Viaja con confianza'),
          _t(
            'خطط للمسار بين المدن واستعن بالمصادر الرسمية لتأكيد المواعيد والأسعار.',
            'Plan routes between cities and use official providers to confirm schedules and prices.',
            'Planifiez vos trajets entre les villes et consultez les opérateurs officiels pour confirmer horaires et tarifs.',
            'Planifica rutas entre ciudades y consulta a los operadores oficiales para confirmar horarios y precios.',
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            key: const ValueKey('fan_hub_route_planner_tile'),
            leading: CircleAvatar(backgroundColor: const Color(0xFFFFE8EC), child: Icon(Icons.alt_route, color: red)),
            title: Text(_t('مخطط الطريق بين المدن', 'Intercity route planner', 'Planificateur interurbain', 'Planificador entre ciudades')),
            subtitle: Text(_t('اعرض مساراً إرشادياً بين المدن المغربية.', 'View an indicative route between Moroccan cities.', 'Consultez un itinéraire indicatif entre les villes marocaines.', 'Consulta una ruta orientativa entre ciudades marroquíes.')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RoutePlannerScreen(language: language))),
          ),
        ),
        const SizedBox(height: 10),
        _notice(
          _t(
            'قبل الانطلاق: تحقق من مواعيد القطارات والحافلات لدى ONCF وCTM، ومن حالة الطرق والتنبيهات المحلية. لا يعرض هذا المركز حجوزات مؤكدة أو تذاكر للبيع.',
            'Before departure: confirm train and bus times with ONCF and CTM, and check road conditions and local alerts. This hub does not sell tickets or provide confirmed bookings.',
            'Avant le départ : vérifiez les horaires des trains et des bus auprès de l’ONCF et de CTM, ainsi que l’état des routes et les alertes locales. Cet espace ne vend pas de billets et ne confirme aucune réservation.',
            'Antes de salir: confirma los horarios de trenes y autobuses con ONCF y CTM, y consulta el estado de las carreteras y las alertas locales. Este centro no vende billetes ni confirma reservas.',
          ),
        ),
      ],
    );
  }

  Widget _hero(Color navy, Color red, IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [navy, const Color(0xFF344D70), red.withValues(alpha: 0.88)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 34),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: Colors.white, height: 1.45)),
        ],
      ),
    );
  }

  Widget _notice(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAD7B7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF8A5A16)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
        ],
      ),
    );
  }
}

class _Phrase {
  const _Phrase(this.darija, this.arMeaning, this.en, this.fr, this.es);

  final String darija;
  final String arMeaning;
  final String en;
  final String fr;
  final String es;
}
