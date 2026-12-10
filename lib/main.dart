import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/route_planner_screen.dart';
import 'screens/hajj_umrah_screen.dart';
import 'screens/fan_2030_hub_screen.dart';
import 'models/stadium.dart';
import 'services/firestore_service.dart';
import 'services/favorites_service.dart';
import 'services/background_service.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'travel_dashboard.dart';
import 'theme/sirsir_theme.dart';
import 'widgets/north_morocco_hero.dart';
import 'widgets/home_service_sections.dart';
import 'widgets/image_credit_info_button.dart';

// Supported interface languages: Arabic, English, French and Spanish.
final ValueNotifier<String> appLanguage = ValueNotifier<String>('ar');
bool firebaseReady = false;

Future<void> changeAppLanguage(String language) async {
  appLanguage.value = language;
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString('app_language', language);
}
const Map<String, List<String>> appTranslations = {
  'سير سير 🇲🇦': ['SirSir 🇲🇦', 'SirSir 🇲🇦', 'SirSir 🇲🇦'],
  'الحج والعمرة': ['Hajj and Umrah', 'Hajj et Omra', 'Hach y Umrah'],
  'دليل وإرشادات للمسافر المغربي': ['Guides for Moroccan travellers', 'Guides pour les voyageurs marocains', 'Guías para viajeros marroquíes'],
  'حجوزاتي': ['My bookings', 'Mes réservations', 'Mis reservas'],
  'خريطة المغرب': ['Map of Morocco', 'Carte du Maroc', 'Mapa de Marruecos'],
  'اللغة': ['Language', 'Langue', 'Idioma'],
  'حساب SirSir': ['SirSir account', 'Compte SirSir', 'Cuenta de SirSir'],
  'خدمة الحسابات غير متاحة حالياً. يمكنك استخدام معلومات السفر والخرائط كضيف. يرجى التحقق من إعدادات Firebase واتصال الإنترنت.': ['Account services are temporarily unavailable. You can still use travel information and maps as a guest. Please check Firebase settings and your internet connection.', 'Les services de compte sont temporairement indisponibles. Vous pouvez toujours consulter les informations de voyage et les cartes en tant qu’invité. Vérifiez les paramètres Firebase et votre connexion Internet.', 'Los servicios de cuenta no están disponibles temporalmente. Aún puedes consultar la información de viaje y los mapas como invitado. Comprueba la configuración de Firebase y tu conexión a Internet.'],
  'مخطط الطريق بين المدن': ['Intercity route planner', 'Planificateur d’itinéraires entre villes', 'Planificador de rutas entre ciudades'],
  'المفضلة': ['Favorites', 'Favoris', 'Favoritos'],
  'وجهات مغربية تستحق الزيارة 🇲🇦\nاختر مدينة لعرض المعالم وخيارات الوصول.': ['Moroccan destinations worth visiting 🇲🇦\nChoose a city to explore attractions and arrival options.', 'Des destinations marocaines à visiter 🇲🇦\nChoisissez une ville pour découvrir les sites et les accès.', 'Destinos marroquíes que merecen una visita 🇲🇦\nElige una ciudad para explorar lugares y opciones de llegada.'],
  'لا توجد أماكن مفضلة بعد': ['No saved places yet', 'Aucun lieu enregistré pour le moment', 'Aún no hay lugares guardados'],
  'إزالة من المفضلة': ['Remove from favorites', 'Retirer des favoris', 'Quitar de favoritos'],
  'تعذر حفظ التغيير. حاول مرة أخرى.': ['Could not save the change. Please try again.', 'Impossible d’enregistrer la modification. Veuillez réessayer.', 'No se pudo guardar el cambio. Inténtalo de nuevo.'],
  'تعذر تحميل المفضلة. حاول مرة أخرى.': ['Could not load favorites. Please try again.', 'Impossible de charger les favoris. Veuillez réessayer.', 'No se pudieron cargar los favoritos. Inténtalo de nuevo.'],
  'أزقة تاريخية وأسواق تقليدية، وهي جزء من التراث العالمي لليونسكو.': ['Historic alleys and traditional markets, part of the UNESCO World Heritage site.', 'Ruelles historiques et marchés traditionnels faisant partie du site du patrimoine mondial de l’UNESCO.', 'Callejuelas históricas y mercados tradicionales que forman parte del Patrimonio Mundial de la UNESCO.'],
  'قصبة تاريخية وحديقة هادئة في قلب المدينة الزرقاء.': ['A historic kasbah and peaceful garden in the heart of the Blue City.', 'Une kasbah historique et un jardin paisible au cœur de la ville bleue.', 'Una kasbah histórica y un jardín tranquilo en el corazón de la ciudad azul.'],
  'منطقة طبيعية معروفة بمياهها الجارية وإطلالاتها الجبلية.': ['A natural area known for its flowing water and mountain views.', 'Un site naturel connu pour ses eaux courantes et ses vues sur les montagnes.', 'Un paraje natural conocido por sus aguas corrientes y vistas a las montañas.'],
  'مغارة ساحلية شهيرة قرب رأس سبارطيل.': ['A famous coastal cave near Cap Spartel.', 'Une célèbre grotte côtière près du cap Spartel.', 'Una famosa cueva costera cerca del cabo Espartel.'],
  'منطقة ساحلية تطل على المحيط الأطلسي ومضيق جبل طارق.': ['A coastal area overlooking the Atlantic Ocean and the Strait of Gibraltar.', 'Un site côtier donnant sur l’océan Atlantique et le détroit de Gibraltar.', 'Una zona costera con vistas al océano Atlántico y al estrecho de Gibraltar.'],
  'ساحة نابضة بالحياة قرب أسواق المدينة العتيقة.': ['A lively square near the old medina souks.', 'Une place animée près des souks de l’ancienne médina.', 'Una plaza animada cerca de los zocos de la medina antigua.'],
  'معلمة تاريخية بارزة بجوار ضريح محمد الخامس.': ['A prominent historic landmark beside the Mausoleum of Mohammed V.', 'Un monument historique remarquable près du mausolée de Mohammed V.', 'Un monumento histórico destacado junto al mausoleo de Mohammed V.'],
  'بوابة شهيرة تؤدي إلى أزقة فاس البالي التاريخية.': ['A famous gateway to the historic alleys of Fes el-Bali.', 'Une porte célèbre donnant accès aux ruelles historiques de Fès el-Bali.', 'Una puerta famosa que conduce a las callejuelas históricas de Fez el-Bali.'],
  'موقع مرتفع يوفر إطلالة واسعة على مدينة أكادير والخليج.': ['A hilltop site offering wide views of Agadir and its bay.', 'Un site en hauteur offrant une vue panoramique sur Agadir et sa baie.', 'Un mirador elevado con amplias vistas de Agadir y su bahía.'],
  'معلمة معمارية بارزة على ساحل المحيط الأطلسي.': ['A prominent architectural landmark on the Atlantic coast.', 'Un monument architectural remarquable sur la côte atlantique.', 'Un destacado monumento arquitectónico en la costa atlántica.'],
  'اكتشف المغرب معنا': ['Discover Morocco with us', 'Découvrez le Maroc avec nous', 'Descubre Marruecos con nosotros'],
  'رحلتك القادمة تبدأ من هنا': ['Your next journey starts here', 'Votre prochain voyage commence ici', 'Tu próximo viaje comienza aquí'],
  'من الشمال إلى الجنوب': ['From north to south', 'Du nord au sud', 'De norte a sur'],
  'ابحث عن رحلتك': ['Find your trip', 'Recherchez votre trajet', 'Busca tu viaje'],
  'مدينة الانطلاق': ['Departure city', 'Ville de départ', 'Ciudad de salida'],
  'مدينة الوصول': ['Destination city', 'Ville d’arrivée', 'Ciudad de destino'],
  'ابحث عن الرحلات': ['Search trips', 'Rechercher des trajets', 'Buscar viajes'],
  'اختر مدينتين مختلفتين': ['Choose two different cities', 'Choisissez deux villes différentes', 'Elige dos ciudades diferentes'],
  'خدمات سير سير': ['SirSir services', 'Services SirSir', 'Servicios SirSir'],
  'تذاكرك': ['Your tickets', 'Vos billets', 'Tus billetes'],
  'مركز المشجعين 2030': ['Fan & Visitor Hub 2030', 'Espace supporters et visiteurs 2030', 'Centro de aficionados y visitantes 2030'],
  'دليل الملاعب والعبارات وخدمات التنقل': ['Stadium guide, useful phrases and travel tools', 'Guide des stades, expressions utiles et outils de transport', 'Guía de estadios, frases útiles y herramientas de transporte'],
  'رادار الملاعب': ['Stadium guide', 'Guide des stades', 'Guía de estadios'],
  'ملاعب المغرب': ['Moroccan stadiums', 'Stades du Maroc', 'Estadios de Marruecos'],
  'اكتشف المغرب': ['Discover Morocco', 'Découvrir le Maroc', 'Descubre Marruecos'],
  'دليل المدينة': ['City guide', 'Guide de la ville', 'Guía de la ciudad'],
  'المعالم السياحية': ['Tourist attractions', 'Sites touristiques', 'Atracciones turísticas'],
  'المعالم المسجلة في التطبيق': ['Attractions listed in the app', 'Sites répertoriés dans l’application', 'Lugares incluidos en la aplicación'],
  'النقل والوصول': ['Transport & arrival', 'Transport et accès', 'Transporte y llegada'],
  'محطات القطار': ['Train stations', 'Gares ferroviaires', 'Estaciones de tren'],
  'المطارات': ['Airports', 'Aéroports', 'Aeropuertos'],
  'محطات الحافلات': ['Bus stations', 'Gares routières', 'Estaciones de autobuses'],
  'مواقف سيارات الأجرة': ['Taxi ranks', 'Stations de taxis', 'Paradas de taxi'],
  'الطرق السيارة ومداخلها': ['Motorways & access points', 'Autoroutes et accès', 'Autopistas y accesos'],
  'الموانئ': ['Ports', 'Ports', 'Puertos'],
  'ابحث في الخرائط': ['Search in Maps', 'Rechercher sur Maps', 'Buscar en Maps'],
  'المصدر': ['Source', 'Source', 'Fuente'],
  'حقوق الصور ومصادرها': ['Image credits & sources', 'Crédits et sources des images', 'Créditos y fuentes de imágenes'],
  'المصور': ['Photographer / author', 'Photographe / auteur', 'Fotógrafo / autor'],
  'الترخيص': ['License', 'Licence', 'Licencia'],
  'تاريخ التنزيل': ['Download date', 'Date de téléchargement', 'Fecha de descarga'],
  'قيد التنزيل': ['Pending download', 'Téléchargement en attente', 'Descarga pendiente'],
  'تعذر تحميل سجل حقوق الصور.': ['Could not load the image credits register.', 'Impossible de charger le registre des crédits photo.', 'No se pudo cargar el registro de créditos de imágenes.'],
  'قصر آيت بن حدو': ['Ksar of Ait-Ben-Haddou', 'Ksar d’Aït-Ben-Haddou', 'Ksar de Ait Ben Haddou'],
  'مدينة الصويرة العتيقة': ['Medina of Essaouira', 'Médina d’Essaouira', 'Medina de Esauira'],
  'موقع وليلي الأثري': ['Archaeological Site of Volubilis', 'Site archéologique de Volubilis', 'Yacimiento arqueológico de Volubilis'],
  'شلالات أوزود': ['Ouzoud Falls', 'Cascades d’Ouzoud', 'Cascadas de Ouzoud'],
  'مرزوكة وبوابة عرق الشبي': ['Merzouga & Erg Chebbi gateway', 'Merzouga et porte d’Erg Chebbi', 'Merzouga y puerta de Erg Chebbi'],
  'خليج الداخلة': ['Dakhla Bay', 'Baie de Dakhla', 'Bahía de Dajla'],
  'قصر محصن من العمارة الطينية على طريق القوافل بين الصحراء ومراكش، ومدرج ضمن قائمة التراث العالمي لليونسكو.': ['A fortified earthen ksar on the former caravan route between the Sahara and Marrakesh, inscribed on the UNESCO World Heritage List.', 'Un ksar fortifié en terre sur l’ancienne route caravanière entre le Sahara et Marrakech, inscrit au patrimoine mondial de l’UNESCO.', 'Un ksar fortificado de adobe en la antigua ruta caravanera entre el Sáhara y Marrakech, inscrito en la Lista del Patrimonio Mundial de la UNESCO.'],
  'مدينة ساحلية محصنة من القرن الثامن عشر وميناء تاريخي مدرج ضمن قائمة التراث العالمي لليونسكو.': ['An 18th-century fortified coastal town and historic port inscribed on the UNESCO World Heritage List.', 'Une ville côtière fortifiée du XVIIIe siècle et un port historique inscrits au patrimoine mondial de l’UNESCO.', 'Una ciudad costera fortificada del siglo XVIII y puerto histórico inscrito en la Lista del Patrimonio Mundial de la UNESCO.'],
  'موقع أثري مهم في المغرب، مدرج ضمن قائمة التراث العالمي لليونسكو منذ عام 1997.': ['An important archaeological site in Morocco, inscribed on the UNESCO World Heritage List in 1997.', 'Un site archéologique important au Maroc, inscrit au patrimoine mondial de l’UNESCO en 1997.', 'Un importante yacimiento arqueológico de Marruecos, inscrito en la Lista del Patrimonio Mundial de la UNESCO en 1997.'],
  'شلالات طبيعية في إقليم أزيلال؛ نقطة الخريطة تعريفية للمنطقة وليست مدخل الزيارة.': ['Natural waterfalls in Azilal Province; the map pin is an area reference, not the visitor entrance.', 'Des cascades naturelles dans la province d’Azilal ; le repère cartographique indique la zone, pas l’entrée des visiteurs.', 'Cascadas naturales en la provincia de Azilal; el marcador indica la zona, no la entrada de visitantes.'],
  'قرية بوابة قرب كثبان عرق الشبي في الصحراء الشرقية؛ الإحداثيات للقرية وليست نقطة مخيم أو جولة.': ['A gateway village beside the Erg Chebbi dunes in eastern Morocco; coordinates mark the village, not a camp or tour meeting point.', 'Un village-porte près des dunes de l’Erg Chebbi dans l’est du Maroc ; les coordonnées indiquent le village, pas un camp ou un point de rendez-vous.', 'Un pueblo de acceso junto a las dunas de Erg Chebbi, en el este de Marruecos; las coordenadas señalan el pueblo, no un campamento ni un punto de encuentro.'],
  'خليج بحري صحراوي؛ الإحداثيات مؤشر للمنطقة وليست مدخل الميناء أو نقطة نشاط.': ['A Saharan marine bay; coordinates are an area marker, not the port entrance or an activity meeting point.', 'Une baie marine saharienne ; les coordonnées indiquent la zone, pas l’entrée du port ni un point d’activité.', 'Una bahía marina sahariana; las coordenadas indican la zona, no la entrada del puerto ni un punto de actividad.'],
  'تُفتح نتائج البحث في الخرائط. لا يعرض التطبيق جداول أو مواعيد نقل مباشرة.': ['Search results open in Maps. The app does not provide live transport timetables.', 'Les résultats s’ouvrent dans Maps. L’application ne fournit pas d’horaires de transport en direct.', 'Los resultados se abren en Maps. La aplicación no ofrece horarios de transporte en directo.'],
  'لا توجد معالم مسجلة لهذه المدينة بعد.': ['No attractions are listed for this city yet.', 'Aucun site n’est encore répertorié pour cette ville.', 'Todavía no hay lugares registrados para esta ciudad.'],
  'أماكن سياحية وخرائط': ['Places and maps', 'Lieux touristiques et cartes', 'Lugares turísticos y mapas'],
  'الحجز الرسمي للتذاكر': ['Official ticket booking', 'Réservation officielle des billets', 'Reserva oficial de billetes'],
  'انتقل إلى المنصات الرسمية للتحقق من المواعيد والأسعار وإتمام الدفع بأمان.': ['Visit official platforms to check schedules and prices and pay securely.', 'Consultez les plateformes officielles pour vérifier les horaires et les prix et payer en toute sécurité.', 'Visita las plataformas oficiales para consultar horarios y precios y pagar de forma segura.'],
  'هذه نسخة تجريبية. مواعيد الرحلات والأسعار المعروضة ليست بيانات مباشرة أو عروض حجز مؤكدة.': ['This is a demo. Trip times and prices are not live data or confirmed booking offers.', 'Ceci est une version démo. Les horaires et les prix ne sont pas des données en direct ni des offres confirmées.', 'Esta es una versión de prueba. Los horarios y precios no son datos en directo ni ofertas confirmadas.'],
  'تعذر فتح الموقع. تحقق من اتصال الإنترنت وحاول مجدداً.': ['Could not open the website. Check your internet connection and try again.', 'Impossible d’ouvrir le site. Vérifiez votre connexion Internet et réessayez.', 'No se pudo abrir el sitio. Comprueba tu conexión a Internet e inténtalo de nuevo.'],
  'المدينة العتيقة': ['Old Medina', 'Ancienne médina', 'Medina antigua'],
  'قصبة شفشاون': ['Chefchaouen Kasbah', 'Kasbah de Chefchaouen', 'Kasbah de Chefchaouen'],
  'رأس الماء': ['Ras El Maa', 'Ras El Maa', 'Ras El Maa'],
  'مغارة هرقل': ['Hercules Cave', 'Grottes d’Hercule', 'Cuevas de Hércules'],
  'رأس سبارطيل': ['Cape Spartel', 'Cap Spartel', 'Cabo Espartel'],
  'ساحة جامع الفنا': ['Jemaa el-Fnaa Square', 'Place Jemaa el-Fna', 'Plaza Jemaa el-Fna'],
  'صومعة حسان': ['Hassan Tower', 'Tour Hassan', 'Torre Hassan'],
  'باب بوجلود': ['Bab Boujloud', 'Bab Boujloud', 'Bab Boujloud'],
  'قصبة أكادير أوفلا': ['Agadir Oufella Kasbah', 'Kasbah d’Agadir Oufella', 'Kasbah de Agadir Oufella'],
  'مسجد الحسن الثاني': ['Hassan II Mosque', 'Mosquée Hassan II', 'Mezquita Hassan II'],
  'لا توجد رحلات تجريبية لهذا المسار حالياً.': ['No demo trips are currently listed for this route.', 'Aucun trajet démo n’est actuellement proposé pour cet itinéraire.', 'No hay viajes de prueba disponibles para esta ruta.'],
  'نتائج تجريبية': ['Demo results', 'Résultats de démonstration', 'Resultados de prueba'],
  'بيانات المسافر': ['Passenger details', 'Informations du voyageur', 'Datos del pasajero'],
  'الاسم الكامل': ['Full name', 'Nom complet', 'Nombre completo'],
  'رقم الهاتف': ['Phone number', 'Numéro de téléphone', 'Número de teléfono'],
  'إنشاء حجز تجريبي': ['Create demo booking', 'Créer une réservation démo', 'Crear reserva de prueba'],
  'تفاصيل الحجز': ['Booking details', 'Détails de la réservation', 'Detalles de la reserva'],
  'تم إنشاء الحجز التجريبي': ['Demo booking created', 'Réservation démo créée', 'Reserva de prueba creada'],
  'العودة إلى الرئيسية': ['Back to home', 'Retour à l’accueil', 'Volver al inicio'],
  'لا توجد حجوزات في هذه الجلسة': ['No bookings in this session', 'Aucune réservation dans cette session', 'No hay reservas en esta sesión'],
  'معلومات الملعب': ['Stadium information', 'Informations sur le stade', 'Información del estadio'],
  'المدينة': ['City', 'Ville', 'Ciudad'],
  'السعة': ['Capacity', 'Capacité', 'Capacidad'],
  'معلومات': ['Information', 'Informations', 'Información'],
  'برنامج تأهيل SONARGES نحو 2030': ['SONARGES stadium readiness programme towards 2030', 'Programme de préparation des stades SONARGES vers 2030', 'Programa de preparación de estadios de SONARGES hacia 2030'],
  'برنامج التأهيل الرسمي': ['Official stadium programme', 'Programme officiel de modernisation', 'Programa oficial de modernización'],
  'مرشح ضمن برنامج تأهيل SONARGES': ['Included in the SONARGES readiness programme', 'Inscrit au programme de modernisation de SONARGES', 'Incluido en el programa de preparación de SONARGES'],
  'هذه الملاعب ضمن برنامج SONARGES لتحديث البنية الرياضية استعداداً لعام 2030. لا يعني ذلك تخصيص مباريات FIFA لأي ملعب. راجع المصدر الرسمي.': ['These venues are part of SONARGES infrastructure modernisation for 2030. This does not mean FIFA match allocation to any stadium. Check the official source.', 'Ces enceintes font partie du programme de modernisation des infrastructures de SONARGES pour 2030. Cela ne signifie pas qu’un match FIFA leur a été attribué. Consultez la source officielle.', 'Estos recintos forman parte del programa de modernización de infraestructuras de SONARGES para 2030. Esto no significa que FIFA haya asignado partidos a ningún estadio. Consulta la fuente oficial.'],
  'الملاعب الستة مدرجة ضمن برنامج SONARGES للطريق إلى 2030؛ ولا يعني ذلك تخصيص مباريات FIFA أو تأكيد استضافة مباراة بعينها. السعات المستهدفة قيد التحقق من المصادر الرسمية.': ['The six venues are listed in SONARGES Road to 2030. This does not confirm FIFA match allocation or hosting of any specific match. Target capacities remain subject to official verification.', 'Les six enceintes figurent dans la feuille de route SONARGES 2030. Cela ne confirme aucune attribution de match FIFA ni l’accueil d’un match précis. Les capacités cibles restent à vérifier auprès des sources officielles.', 'Los seis recintos figuran en la hoja de ruta SONARGES 2030. Esto no confirma asignaciones de partidos de FIFA ni la celebración de un partido concreto. Las capacidades objetivo siguen pendientes de verificación oficial.'],
  'المصدر الرسمي': ['Official source', 'Source officielle', 'Fuente oficial'],

  'مشروع ملعب جديد في إقليم بن سليمان ضمن برنامج SONARGES للطريق إلى 2030.': ['A new stadium project in Benslimane Province under the SONARGES Road to 2030 programme.', 'Un nouveau projet de stade dans la province de Benslimane dans le cadre de la feuille de route SONARGES 2030.', 'Un nuevo proyecto de estadio en la provincia de Benslimane dentro de la hoja de ruta SONARGES 2030.'],
  'مركب رياضي بالرباط ضمن برنامج تحديث البنية الرياضية للطريق إلى 2030.': ['A sports complex in Rabat included in the 2030 infrastructure modernisation programme.', 'Un complexe sportif à Rabat inscrit au programme de modernisation des infrastructures vers 2030.', 'Un complejo deportivo en Rabat incluido en el programa de modernización de infraestructuras hacia 2030.'],
  'ملعب مراكش ضمن برنامج SONARGES لتحديث الملاعب وفق المعايير الدولية.': ['Marrakech stadium in the SONARGES programme to upgrade venues to international standards.', 'Le stade de Marrakech fait partie du programme SONARGES de mise à niveau selon les normes internationales.', 'El estadio de Marrakech forma parte del programa SONARGES para adaptar los recintos a las normas internacionales.'],
  'ملعب طنجة ضمن برنامج SONARGES لتحديث الملاعب وفق المعايير الدولية.': ['Tangier stadium in the SONARGES programme to upgrade venues to international standards.', 'Le stade de Tanger fait partie du programme SONARGES de mise à niveau selon les normes internationales.', 'El estadio de Tánger forma parte del programa SONARGES para adaptar los recintos a las normas internacionales.'],
  'ملعب أكادير ضمن برنامج SONARGES لتحديث الملاعب وفق المعايير الدولية.': ['Agadir stadium in the SONARGES programme to upgrade venues to international standards.', 'Le stade d’Agadir fait partie du programme SONARGES de mise à niveau selon les normes internationales.', 'El estadio de Agadir forma parte del programa SONARGES para adaptar los recintos a las normas internacionales.'],
  'المركب الرياضي بفاس ضمن برنامج SONARGES للتحديث والتشغيل.': ['The Fez sports complex is included in the SONARGES modernisation and operation programme.', 'Le complexe sportif de Fès est inclus dans le programme de modernisation et d’exploitation de SONARGES.', 'El complejo deportivo de Fez está incluido en el programa de modernización y gestión de SONARGES.'],
  'حالة الترشيح': ['Nomination status', 'Statut de candidature', 'Estado de candidatura'],
  'مرشح': ['Candidate', 'Candidat', 'Candidato'],
  'مؤكد': ['Confirmed', 'Confirmé', 'Confirmado'],
  'مرفوض': ['Rejected', 'Rejeté', 'Rechazado'],
  'الحالة التشغيلية': ['Operational status', 'État opérationnel', 'Estado operativo'],
  'جاهز': ['Ready', 'Prêt', 'Listo'],
  'قيد التشغيل': ['Operational', 'En service', 'En funcionamiento'],
  'قيد الإنشاء': ['Under construction', 'En construction', 'En construcción'],
  'قيد التجديد': ['Under renovation', 'En rénovation', 'En renovación'],
  'مخطط': ['Planned', 'Prévu', 'Planificado'],
  'قيد التحقق': ['Pending verification', 'En attente de vérification', 'Pendiente de verificación'],
  'السعة المستهدفة': ['Target capacity', 'Capacité cible', 'Capacidad prevista'],
  'آخر تحقق': ['Last verified', 'Dernière vérification', 'Última verificación'],
  'لم يتم التحقق بعد': ['Not verified yet', 'Pas encore vérifié', 'Aún no verificado'],

  'الرحلات المتاحة': ['Available trips', 'Trajets disponibles', 'Viajes disponibles'],
  'تاريخ السفر: ': ['Travel date: ', 'Date du voyage : ', 'Fecha del viaje: '],
  'هذا لا يعني عدم وجود رحلات حقيقية؛ التطبيق لم يتصل بعد بمصادر الشركات.': ['This does not mean real trips are unavailable; the app is not yet connected to transport providers.', 'Cela ne signifie pas qu’il n’existe aucun trajet réel ; l’application n’est pas encore connectée aux transporteurs.', 'Esto no significa que no haya viajes reales; la aplicación aún no está conectada a los proveedores.'],
  'الانطلاق': ['Departure', 'Départ', 'Salida'],
  'الوصول': ['Arrival', 'Arrivée', 'Llegada'],
  'متابعة الحجز': ['Continue booking', 'Continuer la réservation', 'Continuar reserva'],
  'ملاحظة: هذا حجز تجريبي محلي، ولا يتم إرسال بياناتك إلى شركة نقل أو إصدار تذكرة سفر صالحة.': ['Note: This is a local demo booking. Your details are not sent to a transport company and no valid travel ticket is issued.', 'Remarque : il s’agit d’une réservation démo locale. Vos données ne sont pas envoyées à un transporteur et aucun billet valide n’est émis.', 'Nota: Esta es una reserva de prueba local. Tus datos no se envían a ninguna empresa de transporte ni se emite un billete válido.'],
  'يرجى إدخال الاسم ورقم هاتف صحيح': ['Please enter your name and a valid phone number', 'Veuillez saisir votre nom et un numéro de téléphone valide', 'Introduce tu nombre y un número de teléfono válido'],
  'رقم الحجز': ['Booking reference', 'Référence de réservation', 'Referencia de reserva'],
  'الشركة': ['Operator', 'Compagnie', 'Compañía'],
  'ساعة السفر': ['Departure time', 'Heure de départ', 'Hora de salida'],
  'التاريخ': ['Date', 'Date', 'Fecha'],
  'السعر التجريبي': ['Demo price', 'Prix indicatif', 'Precio de prueba'],
  'هذا ليس تذكرة نقل رسمية ولا يؤكد مقعداً لدى الشركة.': ['This is not an official transport ticket and does not confirm a seat with the operator.', 'Ceci n’est pas un billet officiel et ne confirme aucune place auprès du transporteur.', 'Esto no es un billete oficial ni confirma un asiento con la compañía.'],
  'المرجع: ': ['Reference: ', 'Référence : ', 'Referencia: '],
  'ملعب ابن بطوطة': ['Ibn Batouta Stadium', 'Stade Ibn Batouta', 'Estadio Ibn Batouta'],
  'ملعب الحسن الثاني الكبير': ['Grand Stade Hassan II', 'Grand Stade Hassan II', 'Gran Estadio Hassan II'],
  'الملعب الكبير لطنجة': ['Grand Stade de Tanger', 'Grand Stade de Tanger', 'Gran Estadio de Tánger'],
  'الملعب الكبير لأكادير': ['Grand Stade d’Agadir', 'Grand Stade d’Agadir', 'Gran Estadio de Agadir'],
  'ملعب الأمير مولاي عبد الله': ['Prince Moulay Abdellah Stadium', 'Stade du Prince Moulay Abdellah', 'Estadio Príncipe Moulay Abdellah'],
  'الملعب الكبير لمراكش': ['Marrakech Grand Stadium', 'Grand Stade de Marrakech', 'Gran Estadio de Marrakech'],
  'ملعب أدرار': ['Adrar Stadium', 'Stade Adrar', 'Estadio Adrar'],
  'المركب الرياضي بفاس': ['Fez Sports Complex', 'Complexe sportif de Fès', 'Complejo deportivo de Fez'],
  'رادار ملاعب المغرب': ['Morocco Stadium Guide', 'Guide des stades du Maroc', 'Guía de estadios de Marruecos'],
  'السعة: ': ['Capacity: ', 'Capacité : ', 'Capacidad: '],

  'هذه الملاعب ضمن برنامج SONARGES للطريق إلى 2030. لا تعتبر هذه الصفحة إعلاناً عن تخصيص مباريات FIFA أو استضافة مباراة بعينها.': ['These venues are part of SONARGES Road to 2030. This page does not announce FIFA match allocation or confirm that a specific match will be hosted here.', 'Ces enceintes font partie de la feuille de route SONARGES 2030. Cette page n’annonce aucune attribution de match FIFA et ne confirme pas l’accueil d’un match précis.', 'Estos recintos forman parte de la hoja de ruta SONARGES 2030. Esta página no anuncia asignaciones de partidos FIFA ni confirma que se dispute aquí un partido concreto.'],
  'تعذر فتح الخرائط. تحقق من اتصال الإنترنت.': ['Could not open maps. Check your internet connection.', 'Impossible d’ouvrir les cartes. Vérifiez votre connexion Internet.', 'No se pudieron abrir los mapas. Comprueba tu conexión a Internet.'],
  'افتح على الخريطة': ['Open map', 'Ouvrir la carte', 'Abrir mapa'],
  'هذه اقتراحات تعريفية للزيارة. تحقق من أوقات العمل وشروط الدخول قبل التنقل.': ['These are suggested places to visit. Check opening hours and entry requirements before travelling.', 'Ces lieux sont proposés à titre indicatif. Vérifiez les horaires et les conditions d’accès avant de vous déplacer.', 'Estos son lugares sugeridos para visitar. Comprueba los horarios y las condiciones de acceso antes de desplazarte.'],
};
String tr(String source) {
  final values = appTranslations[source];
  if (values == null) return source;
  final index = {'en': 0, 'fr': 1, 'es': 2}[appLanguage.value] ?? -1;
  return index < 0 ? source : values[index];
}
String cityLabel(String city) {
  const names = {
    'طنجة': ['Tangier', 'Tanger', 'Tánger'], 'تطوان': ['Tetouan', 'Tétouan', 'Tetuán'],
    'المضيق': ['Mdiq', 'M’diq', 'Mdiq'], 'مرتيل': ['Martil', 'Martil', 'Martil'],
    'العرائش': ['Larache', 'Larache', 'Larache'], 'القنيطرة': ['Kenitra', 'Kénitra', 'Kenitra'],
    'الرباط': ['Rabat', 'Rabat', 'Rabat'], 'الدار البيضاء': ['Casablanca', 'Casablanca', 'Casablanca'],
    'المحمدية': ['Mohammedia', 'Mohammedia', 'Mohammedia'], 'الجديدة': ['El Jadida', 'El Jadida', 'El Jadida'],
    'آسفي': ['Safi', 'Safi', 'Safi'], 'الصويرة': ['Essaouira', 'Essaouira', 'Essaouira'],
    'أكادير': ['Agadir', 'Agadir', 'Agadir'], 'مراكش': ['Marrakech', 'Marrakech', 'Marrakech'],
    'بني ملال': ['Beni Mellal', 'Béni Mellal', 'Beni Mellal'], 'خريبكة': ['Khouribga', 'Khouribga', 'Khouribga'],
    'فاس': ['Fez', 'Fès', 'Fez'], 'مكناس': ['Meknes', 'Meknès', 'Mequinez'],
    'وجدة': ['Oujda', 'Oujda', 'Uchda'], 'الناظور': ['Nador', 'Nador', 'Nador'],
    'الحسيمة': ['Al Hoceima', 'Al Hoceïma', 'Alhucemas'], 'شفشاون': ['Chefchaouen', 'Chefchaouen', 'Chauen'],
    'ورزازات': ['Ouarzazate', 'Ouarzazate', 'Ouarzazate'], 'العيون': ['Laayoune', 'Laâyoune', 'El Aaiún'],
    'بن سليمان': ['Benslimane', 'Benslimane', 'Benslimane'],
    'آيت بن حدو': ['Aït Benhaddou', 'Aït Benhaddou', 'Ait Ben Haddou'],
    'مولاي إدريس زرهون': ['Moulay Idriss Zerhoun', 'Moulay Idriss Zerhoun', 'Mulay Idrís Zerhoun'],
    'أزيلال': ['Azilal', 'Azilal', 'Azilal'],
    'مرزوكة': ['Merzouga', 'Merzouga', 'Merzouga'],
    'الداخلة': ['Dakhla', 'Dakhla', 'Dajla']
  };
  final values = names[city];
  final index = {'en': 0, 'fr': 1, 'es': 2}[appLanguage.value] ?? -1;
  return values == null || index < 0 ? city : values[index];
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Background scheduling is best-effort and must never hold the first frame.
  // Some Android/plugin channel startups can remain pending in restricted
  // environments; bound the wait and let the travel UI start regardless.
  try {
    await BackgroundService.initialize().timeout(const Duration(seconds: 10));
  } catch (error, stack) {
    debugPrint('SirSir background scheduling unavailable or timed out: $error');
    debugPrintStack(stackTrace: stack);
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('SirSir Flutter startup/runtime error: ${details.exceptionAsString()}');
    debugPrintStack(stackTrace: details.stack);
  };
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('SirSir uncaught platform error: $error');
    debugPrintStack(stackTrace: stack);
    return false;
  };

  try {
    final preferences = await SharedPreferences.getInstance();
    final savedLanguage = preferences.getString('app_language');
    if (savedLanguage != null && ['ar', 'en', 'fr', 'es'].contains(savedLanguage)) {
      appLanguage.value = savedLanguage;
    }
  } catch (error, stack) {
    debugPrint('SirSir preferences unavailable during startup: $error');
    debugPrintStack(stackTrace: stack);
  }

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
    debugPrint('SirSir Firebase initialized successfully.');
  } catch (error, stack) {
    debugPrint('SirSir Firebase initialization unavailable: $error');
    debugPrintStack(stackTrace: stack);
    firebaseReady = false;
  }

  runApp(const SirSirApp());
}

const Color primaryRed = Color(0xFFC62828);
const Color darkNavy = Color(0xFF17243A);
const Color backgroundColor = Color(0xFFF5F6FA);

class SirSirApp extends StatelessWidget {
  const SirSirApp({super.key, this.useMockData = false});

  /// Enables deterministic offline fixtures for automated UI and integration tests.
  final bool useMockData;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, language, _) => MaterialApp(
      locale: Locale(language),
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      title: 'SirSir Travel Morocco',
      debugShowCheckedModeBanner: false,
      theme: SirSirTheme.light,
      home: HomeScreen(useMockData: useMockData),
    ));
  }
}

// -------------------- DATA --------------------

class Trip {
  final String company;
  final String origin;
  final String destination;
  final String departure;
  final String arrival;
  final int price;
  final String type;

  const Trip({
    required this.company,
    required this.origin,
    required this.destination,
    required this.departure,
    required this.arrival,
    required this.price,
    required this.type,
  });
}

class Booking {
  final String reference;
  final Trip trip;
  final DateTime date;

  Booking({
    required this.reference,
    required this.trip,
    required this.date,
  });
}

const List<String> moroccanCities = [
  'طنجة',
  'تطوان',
  'المضيق',
  'مرتيل',
  'العرائش',
  'القنيطرة',
  'الرباط',
  'الدار البيضاء',
  'المحمدية',
  'الجديدة',
  'آسفي',
  'الصويرة',
  'أكادير',
  'مراكش',
  'بني ملال',
  'خريبكة',
  'فاس',
  'مكناس',
  'وجدة',
  'الناظور',
  'الحسيمة',
  'شفشاون',
  'ورزازات',
  'آيت بن حدو',
  'مولاي إدريس زرهون',
  'أزيلال',
  'مرزوكة',
  'العيون',
  'الداخلة',
];

const List<Trip> sampleTrips = [
  Trip(
    company: 'CTM',
    origin: 'طنجة',
    destination: 'الدار البيضاء',
    departure: '08:30',
    arrival: '13:30',
    price: 140,
    type: 'حافلة عادية',
  ),
  Trip(
    company: 'Supratours',
    origin: 'طنجة',
    destination: 'الدار البيضاء',
    departure: '10:15',
    arrival: '15:15',
    price: 130,
    type: 'حافلة مريحة',
  ),
  Trip(
    company: 'CTM',
    origin: 'طنجة',
    destination: 'الدار البيضاء',
    departure: '14:00',
    arrival: '19:00',
    price: 170,
    type: 'VIP',
  ),
  Trip(
    company: 'CTM',
    origin: 'تطوان',
    destination: 'الرباط',
    departure: '09:00',
    arrival: '14:30',
    price: 120,
    type: 'حافلة عادية',
  ),
  Trip(
    company: 'Supratours',
    origin: 'مراكش',
    destination: 'أكادير',
    departure: '11:00',
    arrival: '14:00',
    price: 90,
    type: 'حافلة مريحة',
  ),
  Trip(
    company: 'CTM',
    origin: 'الرباط',
    destination: 'فاس',
    departure: '08:00',
    arrival: '11:00',
    price: 85,
    type: 'حافلة عادية',
  ),
];

// -------------------- HOME --------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.useMockData = false});

  final bool useMockData;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String origin = 'طنجة';
  String destination = 'الدار البيضاء';
  DateTime selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('سير سير 🇲🇦'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'SirSir Travel Morocco',
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: tr('اللغة'),
            onSelected: (value) => changeAppLanguage(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, color: SirSirTheme.ink),
                  const SizedBox(width: 4),
                  Text(
                    {'ar': 'العربية', 'en': 'EN', 'fr': 'FR', 'es': 'ES'}[appLanguage.value] ?? 'العربية',
                    style: const TextStyle(color: SirSirTheme.ink, fontWeight: FontWeight.bold),
                  ),
                  const Icon(Icons.arrow_drop_down, color: SirSirTheme.ink),
                ],
              ),
            ),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'ar', child: Text('العربية')),
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'fr', child: Text('Français')),
              PopupMenuItem(value: 'es', child: Text('Español')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.favorite_outline),
            tooltip: tr('المفضلة'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen())),
          ),
          IconButton(
            icon: Icon(Icons.confirmation_number_outlined),
            tooltip: tr('حجوزاتي'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const BookingsScreen(),
              ),
            ),
          ),
          IconButton(
            icon: Icon(firebaseReady ? Icons.account_circle_outlined : Icons.cloud_off_outlined),
            tooltip: tr('حساب SirSir'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => firebaseReady
                    ? AuthScreen(language: appLanguage.value)
                    : const FirebaseUnavailableScreen(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey('home_list'),
          padding: const EdgeInsets.all(16),
          children: [
            const NorthMoroccoHero(),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: HomeServiceGrid(
                onFanHub: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Fan2030HubScreen(language: appLanguage.value),
                  ),
                ),
                onDiscover: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DiscoverScreen()),
                ),
                onBookings: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BookingsScreen()),
                ),
                onTransport: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RoutePlannerScreen(language: appLanguage.value),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Fan2030PromoBanner(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Fan2030HubScreen(language: appLanguage.value),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const NorthernDestinationsStrip(),
            const SizedBox(height: 22),
            TravelDashboard(language: appLanguage.value, useMockData: widget.useMockData),
            SizedBox(height: 22),
            Text(
              tr('ابحث عن رحلتك'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkNavy,
              ),
            ),
            SizedBox(height: 12),
            _citySelector(
              label: tr('مدينة الانطلاق'),
              value: origin,
              icon: Icons.trip_origin,
              onChanged: (value) {
                if (value != null) setState(() => origin = value);
              },
            ),
            SizedBox(height: 10),
            _citySelector(
              label: tr('مدينة الوصول'),
              value: destination,
              icon: Icons.location_on,
              onChanged: (value) {
                if (value != null) setState(() => destination = value);
              },
            ),
            SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(
                    const Duration(days: 365),
                  ),
                );
                if (date != null) {
                  setState(() => selectedDate = date);
                }
              },
              icon: Icon(Icons.calendar_month),
              label: Text(
                'تاريخ السفر: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(15),
              ),
            ),
            SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                icon: Icon(Icons.search),
                label: Text(
                  tr('ابحث عن الرحلات'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () {
                  if (origin == destination) {
                    _message(tr('اختر مدينتين مختلفتين'));
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResultsScreen(
                        origin: origin,
                        destination: destination,
                        travelDate: selectedDate,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 24),
            Text(
              tr('خدمات سير سير'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkNavy,
              ),
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _serviceCard(
                    icon: Icons.confirmation_number,
                    title: tr('حجوزاتي'),
                    subtitle: tr('تذاكرك'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BookingsScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _serviceCard(
                    icon: Icons.stadium,
                    title: tr('رادار الملاعب'),
                    subtitle: tr('ملاعب المغرب'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StadiumScreen(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            _serviceCard(
              icon: Icons.public,
              title: tr('مركز المشجعين 2030'),
              subtitle: tr('دليل الملاعب والعبارات وخدمات التنقل'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Fan2030HubScreen(language: appLanguage.value),
                ),
              ),
            ),
            SizedBox(height: 12),
            _serviceCard(
              icon: Icons.explore,
              title: tr('اكتشف المغرب'),
              subtitle: tr('أماكن سياحية وخرائط'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DiscoverScreen(),
                ),
              ),
            ),
            SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.map_outlined),
                label: Text(tr('خريطة المغرب')),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                onPressed: _openMoroccoMap,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.alt_route),
                label: Text(tr('مخطط الطريق بين المدن')),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => RoutePlannerScreen(language: appLanguage.value)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _serviceCard(
              icon: Icons.mosque,
              title: tr('الحج والعمرة'),
              subtitle: tr('دليل وإرشادات للمسافر المغربي'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HajjUmrahScreen(language: appLanguage.value),
                ),
              ),
            ),
            SizedBox(height: 18),
            Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.verified_user, color: primaryRed),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('الحجز الرسمي للتذاكر'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: darkNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      tr('انتقل إلى المنصات الرسمية للتحقق من المواعيد والأسعار وإتمام الدفع بأمان.'),
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                    SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openOfficialBooking(
                              'https://booking.ctm.ma/',
                            ),
                            icon: Icon(Icons.directions_bus),
                            label: Text('CTM'),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openOfficialBooking(
                              'https://www.oncf-voyages.ma/',
                            ),
                            icon: Icon(Icons.train),
                            label: Text('ONCF'),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openOfficialBooking('https://www.adm.co.ma/fr'),
                            icon: Icon(Icons.add_road),
                            label: Text('الطرق السيارة'),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openOfficialBooking('https://www.royalairmaroc.com/'),
                            icon: Icon(Icons.flight),
                            label: Text('الخطوط الملكية'),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _openOfficialBooking('https://www.visitmorocco.com/ar'),
                      icon: Icon(Icons.travel_explore),
                      label: Text('المكتب الوطني المغربي للسياحة'),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.orange),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr('هذه نسخة تجريبية. مواعيد الرحلات والأسعار المعروضة ليست بيانات مباشرة أو عروض حجز مؤكدة.'),
                      style: TextStyle(fontSize: 12),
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

  Widget _citySelector({
    required String label,
    required String value,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: primaryRed),
          border: InputBorder.none,
        ),
        isExpanded: true,
        items: moroccanCities.map((city) {
          return DropdownMenuItem(
            value: city,
            child: Text(cityLabel(city)),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _serviceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: primaryRed, size: 32),
            SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _openMoroccoMap() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const MoroccoMapScreen()));
  }

  Future<void> _openOfficialBooking(String url) async {
    final uri = Uri.parse(url);
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      _message(tr('تعذر فتح الموقع. تحقق من اتصال الإنترنت وحاول مجدداً.'));
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}

// -------------------- DISCOVER MOROCCO --------------------

class TouristPlace {
  final String name;
  final String city;
  final String description;
  final double latitude;
  final double longitude;
  final String? sourceUrl;
  final String? imageAsset;
  const TouristPlace({
    required this.name,
    required this.city,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.sourceUrl,
    this.imageAsset,
  });

  IconData get icon {
    if (name.contains('قصبة') || name.contains('قصر')) {
      return Icons.account_balance_rounded;
    }
    if (name.contains('شلال') || name.contains('خليج') || name.contains('رأس الماء')) {
      return Icons.water_rounded;
    }
    if (name.contains('مغارة')) {
      return Icons.landscape_rounded;
    }
    if (name.contains('مدينة') || name.contains('مركب')) {
      return Icons.location_city_rounded;
    }
    return Icons.place_rounded;
  }
}

const List<TouristPlace> touristPlaces = [
  TouristPlace(
    name: 'المدينة العتيقة',
    city: 'تطوان',
    imageAsset: 'assets/images/destinations/tetouan.webp',
    description: 'أزقة تاريخية وأسواق تقليدية، وهي جزء من التراث العالمي لليونسكو.',
    latitude: 35.5711, longitude: -5.3724,
  ),
  TouristPlace(
    name: 'قصبة شفشاون',
    city: 'شفشاون',
    imageAsset: 'assets/images/destinations/chefchaouen.webp',
    description: 'قصبة تاريخية وحديقة هادئة في قلب المدينة الزرقاء.',
    latitude: 35.1688, longitude: -5.2636,
  ),
  TouristPlace(
    name: 'خليج الحسيمة',
    city: 'الحسيمة',
    imageAsset: 'assets/images/destinations/al-hoceima.webp',
    description: 'مدينة ساحلية على البحر الأبيض المتوسط، معروفة بخليجها وشواطئها.',
    latitude: 35.2450, longitude: -3.9313,
    sourceUrl: 'https://mapcarta.com/Al_Hoceima',
  ),
  TouristPlace(
    name: 'المدينة العتيقة بأسيلة',
    city: 'أصيلة',
    imageAsset: 'assets/images/destinations/asilah.webp',
    description: 'مدينة ساحلية بأسوار تاريخية وأزقة فنية مطلة على المحيط الأطلسي.',
    latitude: 35.4618, longitude: -6.0377,
    sourceUrl: 'https://mapcarta.com/fr/Asilah',
  ),
  TouristPlace(
    name: 'شاطئ وادي لاو',
    city: 'وادي لاو',
    imageAsset: 'assets/images/destinations/oued-laou.webp',
    description: 'شاطئ متوسطي تحيط به الجبال، عند مصب وادي لاو.',
    latitude: 35.4505, longitude: -5.0930,
    sourceUrl: 'https://mapcarta.com/Oued_Laou',
  ),
  TouristPlace(
    name: 'شاطئ اشطيحات',
    city: 'اشطيحات',
    imageAsset: 'assets/images/destinations/stehat.webp',
    description: 'منطقة ساحلية هادئة على الساحل المتوسطي بإقليم شفشاون.',
    latitude: 35.34068, longitude: -4.95904,
    sourceUrl: 'https://mapcarta.com/fr/32573944',
  ),
  TouristPlace(
    name: 'مدينة طنجة',
    city: 'طنجة',
    imageAsset: 'assets/images/destinations/tangier.webp',
    description: 'مدينة البوغاز عند ملتقى البحر الأبيض المتوسط والمحيط الأطلسي.',
    latitude: 35.7695, longitude: -5.8045,
    sourceUrl: 'https://mapcarta.com/Tangier',
  ),
  TouristPlace(
    name: 'رأس الماء',
    city: 'شفشاون',
    description: 'منطقة طبيعية معروفة بمياهها الجارية وإطلالاتها الجبلية.',
    latitude: 35.1752, longitude: -5.2608,
  ),
  TouristPlace(
    name: 'مغارة هرقل',
    city: 'طنجة',
    description: 'مغارة ساحلية شهيرة قرب رأس سبارطيل.',
    latitude: 35.7595, longitude: -5.9372,
  ),
  TouristPlace(
    name: 'رأس سبارطيل',
    city: 'طنجة',
    description: 'منطقة ساحلية تطل على المحيط الأطلسي ومضيق جبل طارق.',
    latitude: 35.7917, longitude: -5.9230,
  ),
  TouristPlace(
    name: 'ساحة جامع الفنا',
    city: 'مراكش',
    description: 'ساحة نابضة بالحياة قرب أسواق المدينة العتيقة.',
    latitude: 31.6258, longitude: -7.9891,
  ),
  TouristPlace(
    name: 'صومعة حسان',
    city: 'الرباط',
    description: 'معلمة تاريخية بارزة بجوار ضريح محمد الخامس.',
    latitude: 34.0242, longitude: -6.8229 
  ),
  TouristPlace(
    name: 'باب بوجلود',
    city: 'فاس',
    description: 'بوابة شهيرة تؤدي إلى أزقة فاس البالي التاريخية.',
    latitude: 34.0616, longitude: -4.9857,
  ),
  TouristPlace(
    name: 'قصبة أكادير أوفلا',
    city: 'أكادير',
    description: 'موقع مرتفع يوفر إطلالة واسعة على مدينة أكادير والخليج.',
    latitude: 30.4278, longitude: -9.6240,
  ),
  TouristPlace(
    name: 'مسجد الحسن الثاني',
    city: 'الدار البيضاء',
    description: 'معلمة معمارية بارزة على ساحل المحيط الأطلسي.',
    latitude: 33.6084, longitude: -7.6326,
  ),
  TouristPlace(
    name: 'قصر آيت بن حدو',
    city: 'آيت بن حدو',
    imageAsset: 'assets/images/destinations/ait_benhaddou.jpg',
    description: 'قصر محصن من العمارة الطينية على طريق القوافل بين الصحراء ومراكش، ومدرج ضمن قائمة التراث العالمي لليونسكو.',
    latitude: 31.04722,
    longitude: -7.12889,
    sourceUrl: 'https://whc.unesco.org/en/list/444/maps/',
  ),
  TouristPlace(
    name: 'مدينة الصويرة العتيقة',
    city: 'الصويرة',
    imageAsset: 'assets/images/destinations/essaouira.jpg',
    description: 'مدينة ساحلية محصنة من القرن الثامن عشر وميناء تاريخي مدرج ضمن قائمة التراث العالمي لليونسكو.',
    latitude: 31.51411,
    longitude: -9.77031,
    sourceUrl: 'https://whc.unesco.org/en/list/753/maps/',
  ),
  TouristPlace(
    name: 'موقع وليلي الأثري',
    city: 'مولاي إدريس زرهون',
    imageAsset: 'assets/images/destinations/volubilis.jpg',
    description: 'موقع أثري مهم في المغرب، مدرج ضمن قائمة التراث العالمي لليونسكو منذ عام 1997.',
    latitude: 34.07389,
    longitude: -5.55694,
    sourceUrl: 'https://whc.unesco.org/en/list/836/maps/',
  ),
  TouristPlace(
    name: 'شلالات أوزود',
    city: 'أزيلال',
    imageAsset: 'assets/images/destinations/ouzoud.jpg',
    description: 'شلالات طبيعية في إقليم أزيلال؛ نقطة الخريطة تعريفية للمنطقة وليست مدخل الزيارة.',
    latitude: 32.0151,
    longitude: -6.7197,
    sourceUrl: 'https://mapcarta.com/Ouzoud_Falls',
  ),
  TouristPlace(
    name: 'مرزوكة وبوابة عرق الشبي',
    city: 'مرزوكة',
    imageAsset: 'assets/images/destinations/merzouga.jpg',
    description: 'قرية بوابة قرب كثبان عرق الشبي في الصحراء الشرقية؛ الإحداثيات للقرية وليست نقطة مخيم أو جولة.',
    latitude: 31.099,
    longitude: -4.012,
    sourceUrl: 'https://www.visitouarzazate.com/en/destinations/merzouga',
  ),
  TouristPlace(
    name: 'خليج الداخلة',
    city: 'الداخلة',
    imageAsset: 'assets/images/destinations/dakhla.jpg',
    description: 'خليج بحري صحراوي؛ الإحداثيات مؤشر للمنطقة وليست مدخل الميناء أو نقطة نشاط.',
    latitude: 23.75,
    longitude: -15.8333,
    sourceUrl: 'https://rsis.ramsar.org/RISapp/files/RISrep/MA1470RISformer_160218.pdf',
  ),
];


class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<String>> _future;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _future = FavoritesService.getFavorites();
  }

  Future<void> _remove(String name) async {
    if (_saving) return;
    setState(() => _saving = true);
    var saved = false;
    try {
      saved = await FavoritesService.toggleFavorite(name);
    } catch (_) {
      saved = false;
    }
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('تعذر حفظ التغيير. حاول مرة أخرى.'))),
      );
    }
    if (mounted) {
      setState(() {
        _future = saved
            ? FavoritesService.getFavorites()
            : FavoritesService.reloadFavorites();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('المفضلة'))),
    body: FutureBuilder<List<String>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text(tr('تعذر تحميل المفضلة. حاول مرة أخرى.')));
        }
        final saved = snapshot.data ?? <String>[];
        final places = touristPlaces.where((p) => saved.contains(p.name)).toList();
        if (places.isEmpty) {
          return Center(child: Text(tr('لا توجد أماكن مفضلة بعد')));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: places.length,
          itemBuilder: (context, index) {
            final place = places[index];
            return Card(
              child: ListTile(
                title: Text(tr(place.name)),
                subtitle: Text('${cityLabel(place.city)} • ${tr(place.description)}'),
                trailing: IconButton(
                  tooltip: tr('إزالة من المفضلة'),
                  icon: const Icon(Icons.favorite, color: primaryRed),
                  onPressed: _saving ? null : () => _remove(place.name),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  Set<String> _favorites = <String>{};
  @override
  void initState() { super.initState(); _loadFavorites(); }
  bool _savingFavorite = false;

  Future<bool> _loadFavorites({bool reload = false}) async {
    try {
      final names = reload
          ? await FavoritesService.reloadFavorites()
          : await FavoritesService.getFavorites();
      if (mounted) setState(() => _favorites = names.toSet());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _toggleFavorite(TouristPlace place) async {
    if (_savingFavorite) return;
    setState(() => _savingFavorite = true);
    var saved = false;
    var refreshed = false;
    try {
      try {
        saved = await FavoritesService.toggleFavorite(place.name);
      } catch (_) {
        saved = false;
      }
      refreshed = await _loadFavorites(reload: !saved);
      if ((!saved || !refreshed) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('تعذر حفظ التغيير. حاول مرة أخرى.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _savingFavorite = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('اكتشف المغرب')),
        actions: [
          IconButton(
            tooltip: tr('المفضلة'),
            icon: const Icon(Icons.favorite_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FavoritesScreen()),
            ).then((_) => _loadFavorites()),
          ),
          IconButton(
            tooltip: tr('حقوق الصور ومصادرها'),
            icon: const Icon(Icons.copyright),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ImageCreditsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [darkNavy, Color(0xFF344C70), Color(0xFF8E263C)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.explore_outlined, color: Colors.white, size: 34),
                const SizedBox(height: 12),
                Text(
                  tr('وجهات مغربية تستحق الزيارة 🇲🇦\nاختر مدينة لعرض المعالم وخيارات الوصول.'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    height: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('هذه اقتراحات تعريفية للزيارة. تحقق من أوقات العمل وشروط الدخول قبل التنقل.'),
                  style: const TextStyle(color: Colors.white70, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final columns = textScale > 1.15
                  ? 1
                  : (constraints.maxWidth >= 680
                      ? 3
                      : (constraints.maxWidth < 380 ? 1 : 2));
              final cardHeight = columns == 1
                  ? (270.0 + ((textScale - 1) * 120)).clamp(270.0, 390.0).toDouble()
                  : 224.0;
              final imageHeight = columns == 1 ? 158.0 : 122.0;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: touristPlaces.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: cardHeight,
                ),
                itemBuilder: (context, index) {
                  final place = touristPlaces[index];
                  const backgrounds = <List<Color>>[
                    [const Color(0xFF173B57), const Color(0xFF3D7185)],
                    [const Color(0xFF744A3A), const Color(0xFFC18A58)],
                    [const Color(0xFF285B50), const Color(0xFF77A58A)],
                    [const Color(0xFF3D466F), const Color(0xFF7B83B4)],
                  ];
                  final colors = backgrounds[index % backgrounds.length];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    elevation: 2,
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CityGuideScreen(city: place.city),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: imageHeight,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: colors,
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                ),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (place.imageAsset != null)
                                    Image.asset(
                                      place.imageAsset!,
                                      width: double.infinity,
                                      height: double.infinity,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                      errorBuilder: (context, error, stackTrace) {
                                        debugPrint(
                                          'Destination image failed to load '
                                          '(${place.imageAsset}): $error',
                                        );
                                        return Center(
                                          child: Icon(
                                            place.icon,
                                            size: 46,
                                            color: Colors.white,
                                          ),
                                        );
                                      },
                                    ),
                                  if (place.imageAsset != null)
                                    Positioned.fill(
                                      child: Container(
                                        color: Colors.black.withValues(alpha: 0.14),
                                      ),
                                    ),
                                  if (place.imageAsset == null)
                                    const PositionedDirectional(
                                      end: 8,
                                      bottom: 4,
                                      child: Icon(
                                        Icons.landscape_outlined,
                                        size: 78,
                                        color: Color(0x33FFFFFF),
                                      ),
                                    ),
                                  if (place.imageAsset == null)
                                    const Center(
                                      child: Icon(
                                        Icons.place_rounded,
                                        size: 46,
                                        color: Colors.white,
                                      ),
                                    ),
                                  if (place.imageAsset != null)
                                    PositionedDirectional(
                                      bottom: 8,
                                      end: 8,
                                      child: ImageCreditInfoButton(
                                        assetPath: place.imageAsset!,
                                      ),
                                    ),
                                  PositionedDirectional(
                                    top: 6,
                                    end: 6,
                                    child: Material(
                                      color: Colors.white.withValues(alpha: 0.92),
                                      shape: const CircleBorder(),
                                      child: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: tr('المفضلة'),
                                        icon: Icon(
                                          _favorites.contains(place.name)
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: primaryRed,
                                          size: 19,
                                        ),
                                        onPressed: _savingFavorite
                                            ? null
                                            : () => _toggleFavorite(place),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr(place.name),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.location_on_outlined,
                                        size: 13, color: primaryRed),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        cityLabel(place.city),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  tr('دليل المدينة'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: primaryRed,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// -------------------- INTERACTIVE MOROCCO MAP --------------------

class ImageCredit {
  final String filename;
  final String title;
  final String author;
  final String license;
  final String sourceUrl;
  final String downloadDate;

  const ImageCredit({
    required this.filename,
    required this.title,
    required this.author,
    required this.license,
    required this.sourceUrl,
    required this.downloadDate,
  });
}

List<ImageCredit> _parseImageCredits(String markdown) {
  final credits = <ImageCredit>[];
  for (final line in markdown.split('\n')) {
    if (!line.startsWith('|') || line.startsWith('|---')) continue;
    final columns = line.split('|').map((value) => value.trim()).toList();
    if (columns.length < 8 || !(columns[1].endsWith('.webp') || columns[1].endsWith('.jpg') || columns[1].endsWith('.jpeg'))) continue;
    credits.add(
      ImageCredit(
        filename: columns[1],
        title: columns[2],
        author: columns[3],
        license: columns[4],
        sourceUrl: columns[5],
        downloadDate: columns[6],
      ),
    );
  }
  return credits;
}

class ImageCreditsScreen extends StatelessWidget {
  const ImageCreditsScreen({super.key});

  Future<void> _openSource(BuildContext context, String sourceUrl) async {
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null) return;
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('تعذر فتح الموقع. تحقق من اتصال الإنترنت وحاول مجدداً.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('حقوق الصور ومصادرها'))),
      body: FutureBuilder<String>(
        future: DefaultAssetBundle.of(context).loadString('assets/images/CREDITS.md'),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(child: Text(tr('تعذر تحميل سجل حقوق الصور.')));
          }
          final credits = _parseImageCredits(snapshot.data!);
          if (credits.isEmpty) {
            return Center(child: Text(tr('تعذر تحميل سجل حقوق الصور.')));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (var index = 0; index < credits.length; index++) ...[
                  if (index > 0) const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  credits[index].filename,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                tooltip: tr('المصدر'),
                                icon: const Icon(Icons.open_in_new),
                                onPressed: () => _openSource(
                                  context,
                                  credits[index].sourceUrl,
                                ),
                              ),
                            ],
                          ),
                          Text(credits[index].title),
                          const SizedBox(height: 4),
                          Text('${tr('المصور')}: ${credits[index].author}'),
                          Text('${tr('الترخيص')}: ${credits[index].license}'),
                          Text(
                            '${tr('تاريخ التنزيل')}: ${credits[index].downloadDate == 'pending' ? tr('قيد التنزيل') : credits[index].downloadDate}',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class CityGuideScreen extends StatelessWidget {
  final String city;

  const CityGuideScreen({super.key, required this.city});

  Future<void> _openSource(BuildContext context, String sourceUrl) async {
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null) return;
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('تعذر فتح الموقع. تحقق من اتصال الإنترنت وحاول مجدداً.'))),
      );
    }
  }

  Future<void> _openMapSearch(BuildContext context, String term) async {
    final query = Uri.encodeComponent('$term ${cityLabel(city)} Morocco');
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$query',
    );
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('تعذر فتح الخرائط. تحقق من اتصال الإنترنت.'))),
      );
    }
  }

  Widget _transportCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String query,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: primaryRed),
        title: Text(tr(title)),
        subtitle: Text(tr('ابحث في الخرائط')),
        trailing: const Icon(Icons.open_in_new),
        onTap: () => _openMapSearch(context, query),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attractions = touristPlaces.where((place) => place.city == city).toList();
    return Scaffold(
      appBar: AppBar(title: Text(cityLabel(city))),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [darkNavy, Color(0xFF344C70), Color(0xFF8E263C)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_city, color: Colors.white, size: 34),
                const SizedBox(height: 12),
                Text(
                  cityLabel(city),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr('المعالم المسجلة في التطبيق'),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr('المعالم السياحية'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (attractions.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(tr('لا توجد معالم مسجلة لهذه المدينة بعد.')),
              ),
            )
          else
            ...attractions.map(
              (place) => Card(
                child: ListTile(
                  leading: place.imageAsset == null
                      ? const Icon(Icons.place_outlined, color: primaryRed)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  place.imageAsset!,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.place_outlined,
                                    color: primaryRed,
                                  ),
                                ),
                              ),
                              PositionedDirectional(
                                top: 0,
                                end: 0,
                                child: ImageCreditInfoButton(
                                  assetPath: place.imageAsset!,
                                ),
                              ),
                            ],
                          ),
                        ),
                  title: Text(tr(place.name)),
                  subtitle: Text(tr(place.description)),
                  trailing: place.sourceUrl == null
                      ? const Icon(Icons.map_outlined)
                      : IconButton(
                          tooltip: tr('المصدر'),
                          icon: const Icon(Icons.open_in_new),
                          onPressed: () => _openSource(context, place.sourceUrl!),
                        ),
                  onTap: () => _openMapSearch(
                    context,
                    '${place.name} ${cityLabel(city)}',
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          Text(
            tr('النقل والوصول'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _transportCard(
            context,
            icon: Icons.train_rounded,
            title: 'محطات القطار',
            query: 'train stations',
          ),
          _transportCard(
            context,
            icon: Icons.flight_rounded,
            title: 'المطارات',
            query: 'airports',
          ),
          _transportCard(
            context,
            icon: Icons.directions_bus_rounded,
            title: 'محطات الحافلات',
            query: 'bus stations',
          ),
          _transportCard(
            context,
            icon: Icons.local_taxi_rounded,
            title: 'مواقف سيارات الأجرة',
            query: 'taxi ranks',
          ),
          _transportCard(
            context,
            icon: Icons.route,
            title: 'الطرق السيارة ومداخلها',
            query: 'motorway access points',
          ),
          _transportCard(
            context,
            icon: Icons.directions_boat,
            title: 'الموانئ',
            query: 'ports',
          ),
          const SizedBox(height: 10),
          Text(
            tr('تُفتح نتائج البحث في الخرائط. لا يعرض التطبيق جداول أو مواعيد نقل مباشرة.'),
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class MoroccoMapScreen extends StatelessWidget {
  const MoroccoMapScreen({super.key});

  Future<void> _openPlace(TouristPlace place) async {
    final query = Uri.encodeComponent('${place.name} ${place.city} Morocco');
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('خريطة المغرب'))),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(31.8, -6.2),
                initialZoom: 5.2,
                minZoom: 4.5,
                maxZoom: 17,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ma.sirsirtravel.morocco',
                ),
                MarkerLayer(
                  markers: touristPlaces.map((place) => Marker(
                    point: LatLng(place.latitude, place.longitude),
                    width: 46,
                    height: 54,
                    child: GestureDetector(
                      onTap: () => _openPlace(place),
                      child: const Icon(Icons.location_on, color: primaryRed, size: 42),
                    ),
                  )).toList(),
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      'OpenStreetMap contributors',
                      onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: Colors.white,
            child: Text(
              tr('اضغط على علامة المكان لفتحه في خرائط Google.'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------- RESULTS --------------------

class ResultsScreen extends StatelessWidget {
  final String origin;
  final String destination;
  final DateTime travelDate;

  const ResultsScreen({
    super.key,
    required this.origin,
    required this.destination,
    required this.travelDate,
  });

  @override
  Widget build(BuildContext context) {
    final trips = sampleTrips.where((trip) {
      return trip.origin == origin &&
          trip.destination == destination;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(tr('الرحلات المتاحة'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    cityLabel(origin),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward, color: primaryRed),
                Expanded(
                  child: Text(
                    cityLabel(destination),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'تاريخ السفر: ${travelDate.day}/${travelDate.month}/${travelDate.year}',
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 18),
          if (trips.isEmpty)
            Padding(
              padding: EdgeInsets.all(25),
              child: Column(
                children: [
                  Icon(Icons.directions_bus_outlined,
                      size: 55, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    tr('لا توجد رحلات تجريبية لهذا المسار حالياً.'),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'هذا لا يعني عدم وجود رحلات حقيقية؛ التطبيق لم يتصل بعد بمصادر الشركات.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              tr('نتائج تجريبية'),
              style: TextStyle(
                color: primaryRed,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            ...trips.map(
              (trip) => TripCard(
                trip: trip,
                onBook: () => _book(context, trip),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _book(BuildContext context, Trip trip) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(
          trip: trip,
          travelDate: travelDate,
        ),
      ),
    );
  }
}

class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onBook;

  const TripCard({
    super.key,
    required this.trip,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(Icons.directions_bus, color: primaryRed),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    trip.company,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${trip.price} DH',
                  style: const TextStyle(
                    color: primaryRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
              ],
            ),
            const Divider(height: 25),
            Row(
              children: [
                Expanded(
                  child: _timeColumn(tr('الانطلاق'), trip.departure),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, color: Colors.grey),
                ),
                Expanded(
                  child: _timeColumn(tr('الوصول'), trip.arrival),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final tripType = Text(
                  trip.type,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                );
                final bookingButton = FilledButton(
                  onPressed: onBook,
                  child: Text(tr('متابعة الحجز')),
                );
                if (constraints.maxWidth < 340) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      tripType,
                      const SizedBox(height: 8),
                      bookingButton,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: tripType),
                    const SizedBox(width: 8),
                    bookingButton,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeColumn(String label, String time) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(
          time,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// -------------------- BOOKING --------------------

class BookingScreen extends StatefulWidget {
  final Trip trip;
  final DateTime travelDate;

  const BookingScreen({
    super.key,
    required this.trip,
    required this.travelDate,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  bool confirmed = false;
  bool saving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('بيانات المسافر'))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TripCard(
            trip: widget.trip,
            onBook: () {},
          ),
          SizedBox(height: 16),
          TextField(
            controller: nameController,
            decoration: InputDecoration(
              labelText: tr('الاسم الكامل'),
              prefixIcon: Icon(Icons.person),
            ),
          ),
          SizedBox(height: 12),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: tr('رقم الهاتف'),
              prefixIcon: Icon(Icons.phone),
            ),
          ),
          SizedBox(height: 16),
          Text(
            tr('ملاحظة: هذا حجز تجريبي محلي، ولا يتم إرسال بياناتك إلى شركة نقل أو إصدار تذكرة سفر صالحة.'),
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: confirmed || saving ? null : _confirmBooking,
              child: Text(saving ? 'جارٍ الحفظ…' : (firebaseReady && FirebaseAuth.instance.currentUser != null ? 'إرسال طلب الحجز' : tr('إنشاء حجز تجريبي'))),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmBooking() async {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty || phone.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('يرجى إدخال الاسم ورقم هاتف صحيح'))),
      );
      return;
    }

    setState(() => saving = true);
    try {
      var reference = 'SSR${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      final signedIn = firebaseReady && FirebaseAuth.instance.currentUser != null;

      if (signedIn) {
        // This stores a request in the user's Firestore account. It is not a
        // confirmed seat or a ticket issued by the transport operator.
        reference = await FirestoreService().createBooking(
          origin: widget.trip.origin,
          destination: widget.trip.destination,
          travelDate: widget.travelDate,
          passengerName: name,
          passengerPhone: phone,
          providerName: widget.trip.company,
          displayedPrice: widget.trip.price,
        );
      }

      final booking = Booking(
        reference: reference,
        trip: widget.trip,
        date: widget.travelDate,
      );
      BookingStore.add(booking);
      if (!mounted) return;
      setState(() { confirmed = true; saving = false; });
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => TicketScreen(booking: booking)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر حفظ طلب الحجز في حسابك. تحقق من اتصال الإنترنت وقواعد Firestore ثم حاول مجدداً.'),
        ),
      );
    }
  }
  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }
}

class BookingStore {
  static final List<Booking> bookings = [];

  static void add(Booking booking) {
    bookings.add(booking);
  }
}

// -------------------- TICKET --------------------

class TicketScreen extends StatelessWidget {
  final Booking booking;

  const TicketScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final trip = booking.trip;

    return Scaffold(
      appBar: AppBar(title: Text(tr('تفاصيل الحجز'))),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(
              Icons.confirmation_number,
              size: 65,
              color: primaryRed,
            ),
            SizedBox(height: 12),
            Text(
              tr('تم إنشاء الحجز التجريبي'),
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ticketLine(tr('رقم الحجز'), booking.reference),
                    _ticketLine(tr('الشركة'), trip.company),
                    _ticketLine(tr('الانطلاق'), cityLabel(trip.origin)),
                    _ticketLine(tr('الوصول'), cityLabel(trip.destination)),
                    _ticketLine(tr('ساعة السفر'), trip.departure),
                    _ticketLine(
                      tr('التاريخ'),
                      '${booking.date.day}/${booking.date.month}/${booking.date.year}',
                    ),
                    _ticketLine(tr('السعر التجريبي'), '${trip.price} DH'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'هذا ليس تذكرة نقل رسمية ولا يؤكد مقعداً لدى الشركة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: Text(tr('العودة إلى الرئيسية')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ticketLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------- MY BOOKINGS --------------------

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = firebaseReady && FirebaseAuth.instance.currentUser != null;
    return Scaffold(
      appBar: AppBar(title: Text(tr('حجوزاتي'))),
      body: signedIn
          ? StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirestoreService().watchMyBookings(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'تعذر تحميل حجوزاتك السحابية. تحقق من نشر قواعد Firestore واتصال الإنترنت.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) return _emptyBookings();
                return ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final date = data['travelDate'] is Timestamp
                        ? (data['travelDate'] as Timestamp).toDate()
                        : null;
                    final status = data['status']?.toString() ?? 'requested';
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        leading: const Icon(Icons.confirmation_number, color: primaryRed),
                        title: Text('${data['origin'] ?? ''} ← ${data['destination'] ?? ''}'),
                        subtitle: Text(
                          'المرجع: ${doc.id}\n${data['providerName'] ?? ''} • ${date == null ? 'تاريخ غير محدد' : '${date.day}/${date.month}/${date.year}'}\nالحالة: ${status == 'cancelled' ? 'ملغى' : 'طلب قيد المعالجة'}',
                        ),
                        isThreeLine: true,
                        trailing: status == 'cancelled'
                            ? const Icon(Icons.cancel_outlined, color: Colors.grey)
                            : IconButton(
                                tooltip: 'إلغاء طلب الحجز',
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () async {
                                  try {
                                    await FirestoreService().cancelMyBooking(doc.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('تم إلغاء طلب الحجز.')),
                                      );
                                    }
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('تعذر إلغاء الطلب. حاول لاحقاً.')),
                                      );
                                    }
                                  }
                                },
                              ),
                      ),
                    );
                  },
                );
              },
            )
          : _guestBookings(),
    );
  }

  Widget _emptyBookings() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.luggage, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text(tr('لا توجد حجوزات في هذه الجلسة')),
        ],
      ),
    );
  }

  Widget _guestBookings() {
    final bookings = BookingStore.bookings.reversed.toList();
    if (bookings.isEmpty) return _emptyBookings();
    return ListView.builder(
      padding: const EdgeInsets.all(15),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        return Card(
          color: Colors.white,
          child: ListTile(
            leading: const Icon(Icons.confirmation_number, color: primaryRed),
            title: Text('${booking.trip.origin} ← ${booking.trip.destination}'),
            subtitle: Text(
              '${tr('المرجع: ')}${booking.reference}\n${booking.trip.company} - ${booking.trip.price} DH',
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}

// -------------------- STADIUM RADAR --------------------

class StadiumScreen extends StatelessWidget {
  const StadiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('رادار ملاعب المغرب'))),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: darkNavy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(Icons.stadium, color: Colors.white, size: 40),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr('برنامج تأهيل SONARGES نحو 2030'),
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: primaryRed),
              title: Text(tr('برنامج التأهيل الرسمي')),
              subtitle: Text(tr('هذه الملاعب ضمن برنامج SONARGES لتحديث البنية الرياضية استعداداً لعام 2030. لا يعني ذلك تخصيص مباريات FIFA لأي ملعب. راجع المصدر الرسمي.')),
              trailing: Icon(Icons.open_in_new),
              onTap: () => launchUrl(
                Uri.parse('https://www.sonarges.ma/horizon-2030/'),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ),
          SizedBox(height: 8),
          ...stadiums.map(
            (stadium) => Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(Icons.stadium, color: primaryRed),
                ),
                title: Text(
                  tr(stadium.name),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${cityLabel(stadium.city)} • ${tr('السعة: ')}${stadium.capacity}',
                ),
                trailing: Icon(Icons.arrow_forward_ios, size: 15),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StadiumDetailsScreen(
                        stadium: stadium,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: 8),
          Text(
            tr('الملاعب الستة مدرجة ضمن برنامج SONARGES للطريق إلى 2030؛ ولا يعني ذلك تخصيص مباريات FIFA أو تأكيد استضافة مباراة بعينها. السعات المستهدفة قيد التحقق من المصادر الرسمية.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class StadiumDetailsScreen extends StatelessWidget {
  final Stadium stadium;

  const StadiumDetailsScreen({
    super.key,
    required this.stadium,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('معلومات الملعب'))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Icon(
                Icons.stadium,
                size: 90,
                color: primaryRed,
              ),
            ),
            SizedBox(height: 20),
            Text(
              tr(stadium.name),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 15),
            _detail(Icons.location_city, tr('المدينة'), cityLabel(stadium.city)),
            _detail(Icons.flag_outlined, tr('حالة الترشيح'), tr(stadium.nominationStatusLabel)),
            _detail(Icons.build_outlined, tr('الحالة التشغيلية'), tr(stadium.operationalStatusLabel)),
            _detail(Icons.people, tr('السعة'), stadium.capacity),
            if (stadium.targetCapacity != null)
              _detail(Icons.people_outline, tr('السعة المستهدفة'), stadium.targetCapacity.toString()),
            _detail(
              Icons.verified_outlined,
              tr('آخر تحقق'),
              stadium.lastVerified?.toIso8601String().split('T').first ?? tr('لم يتم التحقق بعد'),
            ),
            _detail(Icons.info_outline, tr('معلومات'), tr(stadium.description)),
            if (stadium.sourceUrl != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(stadium.sourceUrl!);
                    if (uri == null) return;
                    final opened = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!opened && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(tr('تعذر فتح الموقع. تحقق من اتصال الإنترنت وحاول مجدداً.'))),
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: Text(tr('المصدر الرسمي')),
                ),
              ),
            SizedBox(height: 20),
            Text(
              'هذه الملاعب ضمن برنامج SONARGES للطريق إلى 2030. لا تعتبر هذه الصفحة إعلاناً عن تخصيص مباريات FIFA أو استضافة مباراة بعينها.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryRed),
          SizedBox(width: 12),
          Expanded(
            child: Text('$title: $value'),
          ),
        ],
      ),
    );
  }
}


class FirebaseUnavailableScreen extends StatelessWidget {
  const FirebaseUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('حساب SirSir'))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            tr('خدمة الحسابات غير متاحة حالياً. يمكنك استخدام معلومات السفر والخرائط كضيف. يرجى التحقق من إعدادات Firebase واتصال الإنترنت.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, height: 1.6),
          ),
        ),
      ),
    );
  }
}
