import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'services/widget_data_service.dart';
import 'services/file_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/travel_news_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';


class SeaStateGaugePainter extends CustomPainter {
  const SeaStateGaugePainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 9;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()..color = const Color(0xFF345064)..style = PaintingStyle.stroke..strokeWidth = 11..strokeCap = StrokeCap.round;
    final active = Paint()..shader = const SweepGradient(colors: [Color(0xFF25C6B4), Color(0xFFFFD36A), Color(0xFF25C6B4)]).createShader(rect)..style = PaintingStyle.stroke..strokeWidth = 11..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi * .75, math.pi * 1.5, false, track);
    canvas.drawArc(rect, -math.pi * .75, math.pi * 1.5 * progress.clamp(0.0, 1.0).toDouble(), false, active);
    final dotAngle = -math.pi * .75 + math.pi * 1.5 * progress.clamp(0.0, 1.0).toDouble();
    canvas.drawCircle(Offset(center.dx + radius * math.cos(dotAngle), center.dy + radius * math.sin(dotAngle)), 5, Paint()..color = const Color(0xFFFFD36A));
  }

  @override
  bool shouldRepaint(covariant SeaStateGaugePainter oldDelegate) => oldDelegate.progress != progress;
}

/// Weather cache entries expire after six hours; future timestamps are rejected.
const Duration travelNewsTickerDuration = Duration(seconds: 50);

double travelNewsTickerHorizontalOffset({
  required bool isArabic,
  required double progress,
  required double textWidth,
  required double screenWidth,
}) {
  final distance = screenWidth + textWidth;
  return isArabic
      ? -textWidth + progress * distance
      : screenWidth - progress * distance;
}


bool isTravelWeatherCacheFresh(DateTime savedAt, DateTime now) {
  final age = now.difference(savedAt);
  return !age.isNegative && age <= const Duration(hours: 6);
}

/// Prayer times are valid only on the local calendar day they were saved.
bool isTravelPrayerTimesCacheFresh(DateTime savedAt, DateTime now) {
  final age = now.difference(savedAt);
  final isSameLocalDate =
      savedAt.year == now.year &&
      savedAt.month == now.month &&
      savedAt.day == now.day;
  return isSameLocalDate &&
      !age.isNegative &&
      age < const Duration(hours: 6);
}


Map<String, dynamic> addTravelTideExtremes(Map<String, dynamic> marine) {
  final hourly = marine['hourly'];
  if (hourly is! Map<String, dynamic>) return marine;
  final times = hourly['time'];
  final levels = hourly['sea_level_height_msl'];
  if (times is! List || levels is! List || times.length != levels.length) {
    return marine;
  }

  double? minLevel;
  double? maxLevel;
  DateTime? minTime;
  DateTime? maxTime;
  double? latestLevel;
  DateTime? latestTime;
  final now = DateTime.now();
  for (var i = 0; i < levels.length; i++) {
    final rawLevel = levels[i];
    final level = rawLevel is num ? rawLevel.toDouble() : null;
    final rawTime = times[i];
    if (level == null || rawTime is! String) continue;
    final time = DateTime.tryParse(rawTime);
    if (time == null) continue;
    if (minLevel == null || level < minLevel) {
      minLevel = level;
      minTime = time;
    }
    if (maxLevel == null || level > maxLevel) {
      maxLevel = level;
      maxTime = time;
    }
    if (!time.isBefore(now) && (latestTime == null || time.isBefore(latestTime))) {
      latestLevel = level;
      latestTime = time;
    }
  }
  if (minLevel == null || maxLevel == null || minTime == null || maxTime == null) {
    return marine;
  }
  double? firstNumericLevel;
  for (final value in levels) {
    if (value is num) {
      firstNumericLevel = value.toDouble();
      break;
    }
  }
  final currentLevel = latestLevel ?? firstNumericLevel;
  String? activity;
  if (currentLevel != null && maxLevel > minLevel) {
    final position = (currentLevel - minLevel) / (maxLevel - minLevel);
    activity = position >= .70
        ? 'high'
        : position <= .30
            ? 'low'
            : 'moderate';
  }
  return {
    ...marine,
    'tide_extremes': {
      'high': {'value': maxLevel, 'time': maxTime.toIso8601String()},
      'low': {'value': minLevel, 'time': minTime.toIso8601String()},
      'fish_activity_estimate': activity,
    },
  };
}


typedef TravelDashboardDataLoader = Future<Map<String, dynamic>> Function({
  required double latitude,
  required double longitude,
  required String city,
});

typedef TravelDashboardNewsLoader = Future<List<TravelNewsItem>> Function({
  required String language,
});

class TravelDashboard extends StatefulWidget {
  const TravelDashboard({
    super.key,
    this.language = 'ar',
    this.useMockData = false,
    this.animateTickerInMock = false,
    this.initialCity,
    this.initialHourIndex,
    this.dataLoader,
    this.newsLoader,
  });

  final String language;

  /// Uses local deterministic fixtures and performs no network/plugin calls.
  /// This is intended for automated UI, golden and integration tests only.
  final bool useMockData;
  final bool animateTickerInMock;
  final String? initialCity;
  final int? initialHourIndex;

  /// Optional data source seam for deterministic city-refresh widget tests.
  /// Production continues to use the live weather, prayer and marine endpoints.
  final TravelDashboardDataLoader? dataLoader;

  /// Optional news source seam for deterministic loading and error-state tests.
  /// Production continues to use the live TravelNewsService by default.
  final TravelDashboardNewsLoader? newsLoader;

  @override
  State<TravelDashboard> createState() => _TravelDashboardState();
}

class _TravelDashboardState extends State<TravelDashboard> with SingleTickerProviderStateMixin {

  String _tr(String arabic) {
    const translations = <String, List<String>>{
      "خدمة الموقع متوقفة": ["Location services are off", "Les services de localisation sont désactivés", "Los servicios de ubicación están desactivados"],
      "فعّل خدمة الموقع (GPS) في هاتفك، ثم اضغط «موقعي» مرة أخرى.": ["Turn on your phone's location (GPS), then tap “My location” again.", "Activez la localisation (GPS) de votre téléphone, puis appuyez de nouveau sur « Ma position ».", "Activa la ubicación (GPS) del teléfono y vuelve a tocar «Mi ubicación»."],
      "لاحقاً": ["Later", "Plus tard", "Más tarde"],
      "فتح إعدادات الموقع": ["Open location settings", "Ouvrir les paramètres de localisation", "Abrir ajustes de ubicación"],
      "إذن الموقع مطلوب": ["Location permission required", "Autorisation de localisation requise", "Se necesita permiso de ubicación"],
      "سبق رفض إذن الموقع نهائياً. افتح إعدادات التطبيق واسمح بالوصول إلى الموقع أثناء استخدام التطبيق، ثم حاول مجدداً.": ["Location permission was permanently denied. Open app settings and allow location access while using the app, then try again.", "L’autorisation de localisation a été refusée définitivement. Ouvrez les paramètres de l’application et autorisez l’accès pendant son utilisation, puis réessayez.", "El permiso de ubicación se denegó permanentemente. Abre los ajustes de la aplicación y permite el acceso mientras se usa, y vuelve a intentarlo."],
      "إلغاء": ["Cancel", "Annuler", "Cancelar"],
      "إعدادات التطبيق": ["App settings", "Paramètres de l’application", "Ajustes de la aplicación"],
      "لم يتم منح إذن الموقع. يمكنك المحاولة مجدداً أو اختيار المدينة يدوياً.": ["Location permission was not granted. Try again or choose a city manually.", "L’autorisation de localisation n’a pas été accordée. Réessayez ou choisissez une ville manuellement.", "No se concedió el permiso de ubicación. Inténtalo de nuevo o elige una ciudad manualmente."],
      "تعذر تحديد الموقع. تأكد من تشغيل GPS ومنح الإذن، أو اختر المدينة يدوياً.": ["Could not determine your location. Make sure GPS is on and permission is granted, or choose a city manually.", "Impossible de déterminer votre position. Vérifiez que le GPS est activé et que l’autorisation est accordée, ou choisissez une ville manuellement.", "No se pudo determinar tu ubicación. Comprueba que el GPS esté activado y que tengas permiso, o elige una ciudad manualmente."],
      "لا يوجد اتصال حالياً. المعروض بيانات محفوظة وقد لا تعكس الحالة الحالية.": ["You are offline. Saved data is shown and may not reflect current conditions.", "Vous êtes hors ligne. Les données enregistrées sont affichées et peuvent ne pas refléter la situation actuelle.", "No hay conexión. Se muestran datos guardados que pueden no reflejar las condiciones actuales."],
      "تعذر جلب البيانات. تحقق من الإنترنت ثم حدّث الصفحة.": ["Could not retrieve data. Check your connection and refresh the page.", "Impossible de récupérer les données. Vérifiez votre connexion puis actualisez la page.", "No se pudieron obtener los datos. Comprueba la conexión y actualiza la página."],
      "تعذر جلب الأخبار. تحقق من الاتصال ثم أعد المحاولة.": ["Could not load news. Check your connection and try again.", "Impossible de charger les actualités. Vérifiez votre connexion et réessayez.", "No se pudieron cargar las noticias. Comprueba la conexión e inténtalo de nuevo."],
      "إعادة المحاولة": ["Retry", "Réessayer", "Reintentar"],
      "جارٍ تحميل بيانات البحر": ["Loading marine data", "Chargement des données marines", "Cargando datos marinos"],
      "تعذر تحميل بيانات البحر. أعد المحاولة.": ["Could not load marine data. Retry.", "Impossible de charger les données marines. Réessayez.", "No se pudieron cargar los datos marinos. Reintenta."],
      "صحو": ["Clear", "Ciel dégagé", "Despejado"],
      "غائم": ["Cloudy", "Nuageux", "Nublado"],
      "ضباب": ["Fog", "Brouillard", "Niebla"],
      "رذاذ أو أمطار": ["Drizzle or rain", "Bruine ou pluie", "Llovizna o lluvia"],
      "ثلوج": ["Snow", "Neige", "Nieve"],
      "عواصف رعدية": ["Thunderstorms", "Orages", "Tormentas"],
      "متغير": ["Variable", "Variable", "Variable"],
      "تنبيه: قد تؤثر الظروف الجوية على السفر. راجع النشرات الرسمية.": ["Warning: Weather conditions may affect travel. Check official advisories.", "Alerte : les conditions météo peuvent perturber les déplacements. Consultez les bulletins officiels.", "Aviso: las condiciones meteorológicas pueden afectar al viaje. Consulta los boletines oficiales."],
      "الحذر مستحسن: تحقق من الطقس والطرق قبل الانطلاق.": ["Caution advised: Check weather and road conditions before departure.", "Prudence recommandée : vérifiez la météo et l’état des routes avant le départ.", "Se recomienda precaución: comprueba el tiempo y las carreteras antes de salir."],
      "المؤشرات الجوية تبدو ملائمة مبدئياً؛ تابع تحديثات الطريق.": ["Weather indicators appear generally favourable; keep monitoring road updates.", "Les indicateurs météo semblent globalement favorables ; suivez l’évolution de l’état des routes.", "Los indicadores meteorológicos parecen favorables en principio; sigue las actualizaciones de las carreteras."],
      "لا تتوفر قراءة موثوقة للأمواج في هذه النقطة حالياً.": ["No reliable wave reading is currently available for this location.", "Aucune mesure fiable des vagues n’est disponible actuellement pour ce lieu.", "No hay una lectura fiable del oleaje disponible actualmente para este punto."],
      "الأمواج مرتفعة: تجنب الاقتراب من الصخور والحواجز، واتبع تعليمات السلطات المحلية.": ["High waves: Stay away from rocks and breakwaters and follow local authorities' instructions.", "Vagues importantes : éloignez-vous des rochers et des digues et suivez les consignes des autorités locales.", "Oleaje alto: aléjate de las rocas y espigones y sigue las indicaciones de las autoridades locales."],
      "البحر مضطرب نسبياً: توخ الحذر قرب الشاطئ والصخور، ولا تعتمد على هذه القراءة وحدها.": ["The sea is somewhat rough: Be careful near the shore and rocks; do not rely on this reading alone.", "La mer est relativement agitée : soyez prudent près du rivage et des rochers et ne vous fiez pas uniquement à cette mesure.", "El mar está algo agitado: ten cuidado cerca de la costa y las rocas y no te bases solo en esta lectura."],
      "حالة الموج متوسطة تقريباً؛ تحقق من الرياح والمد والجزر والتنبيهات المحلية.": ["Moderate waves: Check wind, tides and local alerts.", "Houle modérée : vérifiez le vent, les marées et les alertes locales.", "Oleaje moderado: comprueba el viento, las mareas y los avisos locales."],
      "ارتفاع الموج منخفض وفق القراءة الحالية، لكن ذلك لا يضمن سلامة السباحة أو الصيد.": ["Wave height is low in the current reading, but this does not guarantee safe swimming or fishing.", "La hauteur des vagues est faible selon la mesure actuelle, mais cela ne garantit pas la sécurité de la baignade ou de la pêche.", "La altura del oleaje es baja según la lectura actual, pero esto no garantiza que nadar o pescar sea seguro."],
      "تحديث البيانات": ["Refresh data", "Actualiser les données", "Actualizar datos"],
      "مؤشرات بحرية": ["Marine indicators", "Indicateurs marins", "Indicadores marinos"],
      "أعلى مستوى متوقع": ["Highest forecast level", "Niveau maximal prévu", "Nivel máximo previsto"],
      "أدنى مستوى متوقع": ["Lowest forecast level", "Niveau minimal prévu", "Nivel mínimo previsto"],
      "مؤشر تقديري (نافذة 3 أيام)": ["Indicative estimate (3-day window)", "Indicateur estimatif (fenêtre de 3 jours)", "Indicador estimativo (ventana de 3 días)"],
      "القيم مشتقة من نموذج Open-Meteo Marine API، وليست توقيتات مد وجزر فلكية دقيقة.": ["Values are derived from the Open-Meteo Marine API model and are not precise astronomical tide times.", "Les valeurs proviennent du modèle Open-Meteo Marine API et ne sont pas des horaires astronomiques précis des marées.", "Los valores proceden del modelo Open-Meteo Marine API y no son horarios astronómicos precisos de mareas."],
      "نشاط الأسماك: تقديري بناءً على مستوى البحر": ["Fish activity: estimated from sea level", "Activité des poissons : estimation basée sur le niveau de la mer", "Actividad de los peces: estimación basada en el nivel del mar"],
      "البيانات قديمة - يرجى التحديث": ["Saved data is stale — please refresh", "Les données enregistrées sont obsolètes — veuillez actualiser", "Los datos guardados están desactualizados — actualiza"],
      "غير متاح حالياً": ["Currently unavailable", "Indisponible actuellement", "No disponible actualmente"],
      "نشاط الأسماك": ["Fish activity", "Activité des poissons", "Actividad de los peces"],
      "لا توجد بيانات موثوقة متاحة": ["No reliable data available", "Aucune donnée fiable disponible", "No hay datos fiables disponibles"],
      "مؤشر نشاط مرتفع (تقديري)": ["Elevated activity (estimate)", "Activité élevée (estimation)", "Actividad elevada (estimación)"],
      "مؤشر نشاط متوسط (تقديري)": ["Moderate activity (estimate)", "Activité modérée (estimation)", "Actividad moderada (estimación)"],
      "مؤشر نشاط منخفض (تقديري)": ["Low activity (estimate)", "Faible activité (estimation)", "Actividad baja (estimación)"],
      "أعلى وأدنى مستوى معروض هما قيمتا التوقع خلال الأيام الثلاثة، وليستا توقيتين فلكيين دقيقين للمد والجزر.": ["The displayed high and low are forecast extremes over three days, not exact astronomical tide times.", "Les niveaux haut et bas affichés sont les extrêmes prévus sur trois jours, et non des horaires astronomiques exacts des marées.", "Los niveles alto y bajo mostrados son extremos previstos durante tres días, no horarios astronómicos exactos de las mareas."],
      "المؤشر مبني على مستوى البحر المتوقع فقط، وليس قياساً فعلياً للأسماك أو ضماناً لظروف الصيد.": ["This indicator is based only on forecast sea level; it is not a fish measurement or a guarantee of fishing conditions.", "Cet indicateur repose uniquement sur le niveau marin prévu ; il ne mesure pas les poissons et ne garantit pas les conditions de pêche.", "Este indicador se basa únicamente en el nivel del mar previsto; no mide peces ni garantiza condiciones de pesca."],
      "مركز معلومات السفر": ["Travel information centre", "Centre d’information voyage", "Centro de información de viaje"],
      "موقعي": ["My location", "Ma position", "Mi ubicación"],
      "تنبيهات السفر • تحقق من الطقس قبل الانطلاق • راجع مواعيد النقل من المصادر الرسمية • تابع تحذيرات البحر المحلية": ["Travel alerts • Check the weather before departure • Confirm transport schedules with official sources • Follow local marine warnings", "Alertes voyage • Vérifiez la météo avant le départ • Consultez les horaires de transport auprès des sources officielles • Suivez les alertes maritimes locales", "Avisos de viaje • Consulta el tiempo antes de salir • Confirma los horarios de transporte en fuentes oficiales • Sigue las alertas marítimas locales"],
      "الطقس الآن": ["Current weather", "Météo actuelle", "Tiempo actual"],
      "حفظ ومشاركة تقرير الطقس": ["Save and share weather report", "Enregistrer et partager le bulletin météo", "Guardar y compartir el informe meteorológico"],
      "الرياح": ["Wind", "Vent", "Viento"],
      "الرطوبة": ["Humidity", "Humidité", "Humedad"],
      "الأمطار": ["Precipitation", "Précipitations", "Precipitación"],
      "الضغط": ["Pressure", "Pression", "Presión"],
      "مؤشر إرشادي وليس تحذيراً رسمياً أو ضماناً لسلامة الطريق.": ["This is an indicative guide, not an official warning or a guarantee of road safety.", "Cet indicateur est fourni à titre informatif ; il ne constitue ni une alerte officielle ni une garantie de sécurité routière.", "Este indicador es orientativo, no es una alerta oficial ni garantiza la seguridad vial."],
      "توقعات خمسة أيام": ["Five-day forecast", "Prévisions sur cinq jours", "Previsión de cinco días"],
      "ضغط منخفض محتمل": ["Possible low pressure", "Basse pression possible", "Posible presión baja"],
      "ضغط مرتفع محتمل": ["Possible high pressure", "Haute pression possible", "Posible presión alta"],
      "ضغط معتدل": ["Moderate pressure", "Pression modérée", "Presión moderada"],
      "حالة البحر": ["Sea conditions", "État de la mer", "Estado del mar"],
      "الساعة المختارة": ["Selected hour", "Heure sélectionnée", "Hora seleccionada"],
      "مستوى سطح البحر": ["Sea level", "Niveau de la mer", "Nivel del mar"],
      "بيانات البحر غير متاحة مؤقتاً": ["Marine data temporarily unavailable", "Données marines temporairement indisponibles", "Datos marinos no disponibles temporalmente"],
      "اتجاه الرياح": ["Wind direction", "Direction du vent", "Dirección del viento"],
      "اتجاه الموج": ["Wave direction", "Direction des vagues", "Dirección del oleaje"],
      "مؤشر تقديري": ["Estimated indicator", "Indicateur estimatif", "Indicador estimado"],
      "غير متاح": ["Unavailable", "Indisponible", "No disponible"],
      "غير متاحة": ["Unavailable", "Indisponible", "No disponible"],
      "بيانات الأمواج غير متاحة لهذه النقطة. اختر مدينة ساحلية.": ["Wave data is unavailable for this location. Choose a coastal city.", "Les données de houle ne sont pas disponibles pour ce lieu. Choisissez une ville côtière.", "No hay datos del oleaje para este punto. Elige una ciudad costera."],
      "ارتفاع الموج": ["Wave height", "Hauteur des vagues", "Altura de las olas"],
      "فترة الموج": ["Wave period", "Période des vagues", "Periodo de las olas"],
      "أقصى ارتفاع متوقع غداً": ["Expected maximum height tomorrow", "Hauteur maximale prévue demain", "Altura máxima prevista para mañana"],
      "ليست بديلاً عن تحذيرات الموانئ أو تعليمات السلامة والإنقاذ.": ["This does not replace port warnings or safety and rescue instructions.", "Ces informations ne remplacent pas les alertes portuaires ni les consignes de sécurité et de sauvetage.", "Esto no sustituye las alertas portuarias ni las instrucciones de seguridad y rescate."],
      "مواقيت الصلاة": ["Prayer times", "Horaires de prière", "Horarios de oración"],
      "الفجر": ["Fajr", "Fajr", "Fajr"],
      "الظهر": ["Dhuhr", "Dhohr", "Dhuhr"],
      "العصر": ["Asr", "Asr", "Asr"],
      "المغرب": ["Maghrib", "Maghrib", "Maghrib"],
      "العشاء": ["Isha", "Isha", "Isha"],
      "طريقة الحساب عامة؛ يُرجى مطابقتها مع التوقيت المحلي المعتمد.": ["The calculation method is general; compare these times with the locally approved timetable.", "La méthode de calcul est générale ; veuillez comparer ces horaires avec ceux officiellement adoptés localement.", "El método de cálculo es general; compara estos horarios con los aprobados localmente."],
      "مصادر متابعة: الأرصاد المغربية • ONCF • CTM. البيانات تتحدث عند فتح الصفحة أو الضغط على تحديث.": ["Sources: Moroccan meteorological service • ONCF • CTM. Data refreshes when this page opens or when you tap refresh.", "Sources : météorologie marocaine • ONCF • CTM. Les données sont actualisées à l’ouverture de cette page ou lorsque vous appuyez sur Actualiser.", "Fuentes: meteorología marroquí • ONCF • CTM. Los datos se actualizan al abrir esta página o al pulsar actualizar."],
      "موقعك الحالي": ["Your current location", "Votre position actuelle", "Tu ubicación actual"],
      "المدينة المختارة": ["Selected city", "Ville sélectionnée", "Ciudad seleccionada"],
      "بيانات محفوظة": ["Saved data", "Données enregistrées", "Datos guardados"],
      "بيانات قديمة": ["Stale data", "Données obsolètes", "Datos desactualizados"],
      "آخر تحديث": ["Last updated", "Dernière mise à jour", "Última actualización"],
      "تعذر حفظ أو مشاركة التقرير": ["Could not save or share the report", "Impossible d’enregistrer ou de partager le rapport", "No se pudo guardar ni compartir el informe"],









      "تقرير الطقس": ["Weather report", "Bulletin météo", "Informe meteorológico"],
      "المدينة": ["City", "Ville", "Ciudad"],
      "درجة الحرارة": ["Temperature", "Température", "Temperatura"],
      "الحالة": ["Condition", "Conditions", "Condición"],
      "معلومات الطقس إرشادية. تحقق من التنبيهات الرسمية المحلية قبل السفر.": ["Indicative weather information. Check official local alerts before travelling.", "Informations météo indicatives. Consultez les alertes locales officielles avant de voyager.", "Información meteorológica orientativa. Consulta los avisos oficiales locales antes de viajar."],
    };
    final values = translations[arabic];
    if (values == null) return arabic;
    final index = const {'en': 0, 'fr': 1, 'es': 2}[widget.language] ?? -1;
    return index < 0 ? arabic : values[index];
  }

  String _cityName(String value) {
    const names = <String, List<String>>{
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
      'الداخلة': ['Dakhla', 'Dakhla', 'Dajla'],
    };
    final index = const {'en': 0, 'fr': 1, 'es': 2}[widget.language] ?? -1;
    return index < 0 ? value : (names[value]?[index] ?? value);
  }

  static const cities = <String, List<double>>{
    'طنجة':[35.7595,-5.8340], 'تطوان':[35.5889,-5.3626], 'المضيق':[35.6850,-5.3250],
    'مرتيل':[35.6167,-5.2750], 'الرباط':[34.0209,-6.8416], 'الدار البيضاء':[33.5731,-7.5898],
    'المحمدية':[33.6866,-7.3830], 'الجديدة':[33.2316,-8.5007], 'آسفي':[32.2994,-9.2372],
    'الصويرة':[31.5085,-9.7595], 'أكادير':[30.4278,-9.5981], 'مراكش':[31.6295,-7.9811],
    'فاس':[34.0331,-5.0003], 'مكناس':[33.8935,-5.5473], 'وجدة':[34.6814,-1.9086],
    'الناظور':[35.1681,-2.9335], 'الحسيمة':[35.2517,-3.9372], 'شفشاون':[35.1688,-5.2636],
    'العرائش':[35.1932,-6.1561], 'القنيطرة':[34.2610,-6.5802], 'بني ملال':[32.3373,-6.3498],
    'خريبكة':[32.8811,-6.9063], 'ورزازات':[30.9335,-6.9370], 'العيون':[27.1536,-13.2033],
    'الداخلة':[23.6848,-15.9580], 'وادي لاو':[35.45,-5.09],
  };
  static const coastalCities = <String>{
    'طنجة', 'المضيق', 'مرتيل', 'الرباط', 'الدار البيضاء', 'المحمدية',
    'الجديدة', 'آسفي', 'الصويرة', 'أكادير', 'الناظور', 'الحسيمة',
    'العرائش', 'القنيطرة', 'العيون', 'الداخلة', 'وادي لاو',
  };

  String city = 'الدار البيضاء';
  bool loading = true;
  String? error;
  Map<String,dynamic>? weather, sea, prayer;
  DateTime? dataUpdatedAt;
  bool usingCachedData = false;
  int selectedMarineHourIndex = 0;
  String location = 'المدينة المختارة';
  List<TravelNewsItem> headlines = [];
  bool newsLoading = false;
  String? newsError;
  bool marineLoading = false;
  bool marineUnavailable = false;
  int _weatherRequestGeneration = 0;
  int _newsRequestGeneration = 0;
  late final AnimationController ticker;

  @override
  void initState() {
    super.initState();
    if (widget.initialCity != null && cities.containsKey(widget.initialCity)) city = widget.initialCity!;
    if (widget.initialHourIndex != null) selectedMarineHourIndex = widget.initialHourIndex!.clamp(0, 47).toInt();
    ticker = AnimationController(
      vsync: this,
      duration: travelNewsTickerDuration,
    );
    if (!widget.useMockData || widget.animateTickerInMock) ticker.repeat();
    if (widget.useMockData) {
      // Keep visual tests deterministic and independent from weather, prayer,
      // marine, news, location, Firebase and home-widget services.
      final today = DateTime.now();
      final hourlyTimes = List.generate(48, (i) => DateTime(today.year, today.month, today.day).add(Duration(hours: i)).toIso8601String().substring(0, 16));
      weather = {
        'hourly': {
          'time': hourlyTimes,
          'temperature_2m': List.generate(48, (i) => 18 + (i % 11)),
          'relative_humidity_2m': List.generate(48, (i) => 45 + (i % 35)),
          'pressure_msl': List.generate(48, (i) => 1008 + (i % 13)),
          'wind_speed_10m': List.generate(48, (i) => 8 + (i % 17)),
          'wind_direction_10m': List.generate(48, (i) => (i * 37) % 360),
        },
        'current': {
          'temperature_2m': 23,
          'relative_humidity_2m': 54,
          'precipitation': 0,
          'weather_code': 1,
          'wind_speed_10m': 12,
          'wind_direction_10m': 285,
          'pressure_msl': 1014,
        },
        'daily': {
          'time': List.generate(
            5,
            (index) => today.add(Duration(days: index)).toIso8601String().substring(0, 10),
          ),
          'weather_code': [1, 2, 0, 3, 1],
          'temperature_2m_min': [15, 16, 14, 15, 16],
          'temperature_2m_max': [24, 25, 23, 24, 25],
          'precipitation_probability_max': [5, 10, 0, 15, 5],
          'wind_speed_10m_max': [18, 20, 16, 22, 19],
          'pressure_msl_mean': [1014, 1013, 1015, 1012, 1014],
        },
      };
      prayer = {
        'timings': {
          'Fajr': '05:30',
          'Dhuhr': '12:20',
          'Asr': '15:30',
          'Maghrib': '18:05',
          'Isha': '19:25',
        },
      };
      sea = widget.initialCity == 'الداخلة' ? null : {
        'hourly': {
          'time': hourlyTimes,
          'wave_height': List.generate(48, (i) => 0.4 + i * 0.06),
          'wave_direction': List.generate(48, (i) => (315 + i * 19) % 360),
          'wave_period': List.generate(48, (i) => 6 + (i % 8) * 0.8),
          'sea_level_height_msl': List.generate(48, (i) => -0.2 + (i % 12) * 0.06),
        },
        'current': {'wave_height': 0.6, 'wave_period': 8, 'wave_direction': 315},
        'daily': {'wave_height_max': [0.7, 0.8, 0.6, 0.9, 0.7]},
        'tide_extremes': {
          'high': {'value': 0.34, 'time': today.add(const Duration(hours: 8)).toIso8601String()},
          'low': {'value': -0.12, 'time': today.add(const Duration(hours: 17)).toIso8601String()},
          'fish_activity_estimate': 'moderate',
        },
      };
      dataUpdatedAt = today;
      loading = false;
      headlines = [];
      newsLoading = false;
      marineLoading = false;
      marineUnavailable = false;
      return;
    }

    // Restore the last selected city. The user can still request GPS manually.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreCity();
      if (widget.newsLoader != null || widget.dataLoader == null) _loadNews();
    });
  }
  @override
  void didUpdateWidget(covariant TravelDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.useMockData && oldWidget.language != widget.language) {
      _loadNews();
    }
  }

  @override
  void dispose() { ticker.dispose(); super.dispose(); }

  Future<void> _gps() async {
    try {
      // If GPS is switched off, guide the user to Android location settings
      // instead of silently falling back to manual city selection.
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;
        final enableGps = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(_tr('خدمة الموقع متوقفة')),
            content: Text(_tr('فعّل خدمة الموقع (GPS) في هاتفك، ثم اضغط «موقعي» مرة أخرى.')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_tr('لاحقاً'))),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(_tr('فتح إعدادات الموقع'))),
            ],
          ),
        );
        if (enableGps == true) await Geolocator.openLocationSettings();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        final openSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(_tr('إذن الموقع مطلوب')),
            content: Text(_tr('سبق رفض إذن الموقع نهائياً. افتح إعدادات التطبيق واسمح بالوصول إلى الموقع أثناء استخدام التطبيق، ثم حاول مجدداً.')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_tr('إلغاء'))),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(_tr('إعدادات التطبيق'))),
            ],
          ),
        );
        if (openSettings == true) await Geolocator.openAppSettings();
        return;
      }

      if (permission == LocationPermission.denied) {
        _msg(_tr('لم يتم منح إذن الموقع. يمكنك المحاولة مجدداً أو اختيار المدينة يدوياً.'));
        return;
      }

      if (!mounted) return;
      setState(() { loading = true; error = null; });
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final nearestCity = _nearestCity(position.latitude, position.longitude);
      city = nearestCity;
      try {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString('travel_city', nearestCity);
        await preferences.setDouble('travel_latitude', position.latitude);
        await preferences.setDouble('travel_longitude', position.longitude);
      } catch (_) {}
      await _load(
        position.latitude,
        position.longitude,
        '${_tr('موقعك الحالي')} • ${_cityName(nearestCity)}',
      );
    } catch (_) {
      if (mounted) {
        setState(() { loading = false; });
        _msg(_tr('تعذر تحديد الموقع. تأكد من تشغيل GPS ومنح الإذن، أو اختر المدينة يدوياً.'));
      }
    }
  }

  Future<void> _loadNews() async {
    final requestGeneration = ++_newsRequestGeneration;
    if (mounted) {
      setState(() {
        newsLoading = true;
        newsError = null;
      });
    }
    try {
      final loader = widget.newsLoader;
      final items = loader == null
          ? await TravelNewsService().fetchLatest(language: widget.language)
          : await loader(language: widget.language);
      if (!mounted || requestGeneration != _newsRequestGeneration) return;
      setState(() {
        headlines = items;
        newsLoading = false;
        newsError = null;
      });
    } catch (_) {
      if (!mounted || requestGeneration != _newsRequestGeneration) return;
      setState(() {
        headlines = [];
        newsLoading = false;
        newsError = _tr('تعذر جلب الأخبار. تحقق من الاتصال ثم أعد المحاولة.');
      });
    }
  }

  String _nearestCity(double latitude, double longitude) {
    var nearest = city;
    var shortestDistance = double.infinity;
    for (final entry in cities.entries) {
      final point = entry.value;
      final distance = Geolocator.distanceBetween(
        latitude,
        longitude,
        point[0],
        point[1],
      );
      if (distance < shortestDistance) {
        shortestDistance = distance;
        nearest = entry.key;
      }
    }
    return nearest;
  }

  String _nearestCoastalCity(double latitude, double longitude) {
    var nearest = 'الدار البيضاء';
    var shortestDistance = double.infinity;
    for (final name in coastalCities) {
      final point = cities[name];
      if (point == null) continue;
      final distance = Geolocator.distanceBetween(
        latitude,
        longitude,
        point[0],
        point[1],
      );
      if (distance < shortestDistance) {
        shortestDistance = distance;
        nearest = name;
      }
    }
    return nearest;
  }

  Future<void> _restoreCity() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('travel_city');
      final savedLat = preferences.getDouble('travel_latitude');
      final savedLon = preferences.getDouble('travel_longitude');
      if (!mounted) return;
      final selectedCity = saved != null && cities.containsKey(saved) ? saved : city;
      if (savedLat != null &&
          savedLon != null &&
          savedLat.isFinite &&
          savedLon.isFinite &&
          savedLat >= -90 &&
          savedLat <= 90 &&
          savedLon >= -180 &&
          savedLon <= 180) {
        city = selectedCity;
        await _load(savedLat, savedLon, selectedCity);
      } else {
        await _loadCity(selectedCity);
      }
    } catch (_) {
      if (mounted) await _loadCity(city);
    }
  }

  Future<void> _loadCity(String name) async {
    city = name;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('travel_city', name);
      final coordinates = cities[name]!;
      await preferences.setDouble('travel_latitude', coordinates[0]);
      await preferences.setDouble('travel_longitude', coordinates[1]);
    } catch (_) {}
    final p = cities[name]!;
    await _load(p[0], p[1], name);
  }
  String _weatherCacheKey(double lat, double lon) =>
      'travel_weather_cache_${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}';

  Future<void> _saveWeatherCache({
    required double lat,
    required double lon,
    required Map<String, dynamic> weatherPayload,
    required Map<String, dynamic> prayerData,
    Map<String, dynamic>? marineData,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_weatherCacheKey(lat, lon), jsonEncode({
        'weather': weatherPayload,
        'prayer': prayerData,
        'sea': marineData,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
      }));
    } catch (_) {
      // Caching is best-effort; a storage failure must not block live data.
    }
  }

  Future<bool> _restoreWeatherCache(
    double lat,
    double lon, {
    required int requestGeneration,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_weatherCacheKey(lat, lon));
      if (raw == null) return false;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;
      final cachedWeather = decoded['weather'];
      final cachedPrayer = decoded['prayer'];
      final cachedSea = decoded['sea'];
      final savedAt = decoded['savedAt'];
      if (cachedWeather is! Map<String, dynamic> ||
          cachedPrayer is! Map<String, dynamic> ||
          savedAt is! int) {
        return false;
      }
      if (!mounted || requestGeneration != _weatherRequestGeneration) {
        return false;
      }
      final cachedAt = DateTime.fromMillisecondsSinceEpoch(savedAt);
      if (!isTravelWeatherCacheFresh(cachedAt, DateTime.now())) {
        if (mounted && requestGeneration == _weatherRequestGeneration) {
          setState(() {
            weather = null;
            prayer = null;
            sea = null;
            dataUpdatedAt = null;
            usingCachedData = false;
            loading = false;
            error = _tr('البيانات قديمة - يرجى التحديث');
          });
        }
        return false;
      }
      setState(() {
        weather = cachedWeather;
        prayer = isTravelPrayerTimesCacheFresh(cachedAt, DateTime.now())
            ? cachedPrayer
            : null;
        sea = cachedSea is Map<String, dynamic> ? cachedSea : null;
        marineLoading = false;
        marineUnavailable = cachedSea is! Map<String, dynamic>;
        dataUpdatedAt = cachedAt;
        usingCachedData = true;
        loading = false;
        error = _tr('لا يوجد اتصال حالياً. المعروض بيانات محفوظة وقد لا تعكس الحالة الحالية.');
      });
      await _syncWeatherWidget(cachedWeather, updatedAt: cachedAt);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<http.Response> _getWithRetry(
    Uri uri, {
    Duration timeout = const Duration(seconds: 12),
  }) async {
    http.Response? lastResponse;
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await http.get(uri).timeout(timeout);
        lastResponse = response;
        if (response.statusCode == 200) return response;
      } catch (exception) {
        lastError = exception;
      }
      if (attempt == 0) await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (lastResponse != null) return lastResponse;
    throw StateError('Request failed after retry: $lastError');
  }

  Future<void> _load(double lat,double lon,String label) async {
    final requestGeneration = ++_weatherRequestGeneration;
    if (!mounted) return;
    setState(() {
      loading = true;
      error = null;
      location = label;
      weather = null;
      prayer = null;
      sea = null;
      marineLoading = true;
      marineUnavailable = false;
      dataUpdatedAt = null;
      usingCachedData = false;
    });
    try {
      final injectedLoader = widget.dataLoader;
      if (injectedLoader != null) {
        final payload = await injectedLoader(
          latitude: lat,
          longitude: lon,
          city: label,
        );
        if (!mounted || requestGeneration != _weatherRequestGeneration) return;
        final injectedWeather = payload['weather'];
        final injectedPrayer = payload['prayer'];
        final injectedMarine = payload['sea'];
        if (injectedWeather is! Map<String, dynamic> ||
            injectedPrayer is! Map<String, dynamic>) {
          throw const FormatException('Injected travel data is incomplete');
        }
        setState(() {
          weather = injectedWeather;
          prayer = injectedPrayer;
          sea = injectedMarine is Map<String, dynamic> ? injectedMarine : null;
          marineLoading = false;
          marineUnavailable = injectedMarine is! Map<String, dynamic>;
          selectedMarineHourIndex = _initialHourlyIndex((injectedWeather['hourly'] as Map<String, dynamic>?)?['time']);
          dataUpdatedAt = DateTime.now();
          usingCachedData = false;
          loading = false;
          error = null;
        });
        return;
      }

      final w=Uri.https('api.open-meteo.com','/v1/forecast',{
        'latitude':'$lat','longitude':'$lon',
        'current':'temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m,wind_direction_10m,pressure_msl',
        'hourly':'temperature_2m,relative_humidity_2m,pressure_msl,wind_speed_10m,wind_direction_10m',
        'daily':'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,wind_speed_10m_max,pressure_msl_mean',
        'forecast_days':'5','timezone':'Africa/Casablanca'});
      final p=Uri.https('api.aladhan.com','/v1/timings',{'latitude':'$lat','longitude':'$lon','method':'21'});
      // Use the nearest supported coastal city to the user's coordinates.
      final marineCity = _nearestCoastalCity(lat, lon);
      final marineCoordinates = cities[marineCity]!;
      final m=Uri.https('marine-api.open-meteo.com','/v1/marine',{
        'latitude':'${marineCoordinates[0]}','longitude':'${marineCoordinates[1]}',
        'current':'wave_height,wave_period,wave_direction',
        'hourly':'wave_height,wave_direction,wave_period,sea_level_height_msl',
        'daily':'wave_height_max','forecast_days':'3',
        'timezone':'Africa/Casablanca'});
      // Start marine retrieval alongside weather and prayer requests. Its failure
      // is isolated so it cannot block or invalidate the other dashboard cards.
      final marineFuture = _getWithRetry(m, timeout: const Duration(seconds: 10))
          .then<Map<String, dynamic>?>((response) {
        if (response.statusCode != 200) return null;
        final decoded = jsonDecode(response.body);
        return decoded is Map<String, dynamic> ? addTravelTideExtremes(decoded) : null;
      }).catchError((_) => null);
      final responses = await Future.wait([
        _getWithRetry(w, timeout: const Duration(seconds: 15)),
        _getWithRetry(p, timeout: const Duration(seconds: 15)),
      ]);
      if (!mounted || requestGeneration != _weatherRequestGeneration) return;
      if (responses[0].statusCode != 200 || responses[1].statusCode != 200) {
        throw const FormatException('Weather or prayer service unavailable');
      }
      final weatherPayload = jsonDecode(responses[0].body) as Map<String, dynamic>;
      final prayerPayload = jsonDecode(responses[1].body) as Map<String, dynamic>;
      final prayerData = prayerPayload['data'];
      if ((prayerPayload['code'] as num?) != 200 ||
          weatherPayload['current'] is! Map<String, dynamic> ||
          weatherPayload['daily'] is! Map<String, dynamic> ||
          prayerData is! Map<String, dynamic> ||
          prayerData['timings'] is! Map<String, dynamic>) {
        throw const FormatException('Unexpected weather or prayer response');
      }
      if (!mounted || requestGeneration != _weatherRequestGeneration) return;
      final updatedAt = DateTime.now();
      setState(() {
        weather = weatherPayload;
        prayer = prayerData;
        sea = null;
        marineLoading = true;
        marineUnavailable = false;
        selectedMarineHourIndex = _initialHourlyIndex((weatherPayload['hourly'] as Map<String, dynamic>?)?['time']);
        dataUpdatedAt = updatedAt;
        usingCachedData = false;
        loading = false;
      });
      final marineData = await marineFuture;
      if (!mounted || requestGeneration != _weatherRequestGeneration) return;
      setState(() {
        sea = marineData;
        marineLoading = false;
        marineUnavailable = marineData == null;
      });
      await _saveWeatherCache(
        lat: lat,
        lon: lon,
        weatherPayload: weatherPayload,
        prayerData: prayerData,
        marineData: marineData,
      );
      await _syncWeatherWidget(weatherPayload, updatedAt: updatedAt);
    } catch (_) {
      if (!mounted || requestGeneration != _weatherRequestGeneration) return;
      final restored = await _restoreWeatherCache(
        lat,
        lon,
        requestGeneration: requestGeneration,
      );
      if (!restored && mounted && requestGeneration == _weatherRequestGeneration && error == null) {
        setState(() {
          loading = false;
          marineLoading = false;
          marineUnavailable = true;
          usingCachedData = false;
          error = _tr('تعذر جلب البيانات. تحقق من الإنترنت ثم حدّث الصفحة.');
        });
      }
    }
  }
  Future<void> _syncWeatherWidget(
    Map<String, dynamic> payload, {
    required DateTime updatedAt,
  }) async {
    final current = payload['current'];
    if (current is! Map<String, dynamic>) return;

    await WidgetDataService.update(
      city: _cityName(city),
      temperature: WidgetDataService.formatTemperature(
        current['temperature_2m'] as num?,
      ),
      condition: _weatherName(current['weather_code']),
      wind: WidgetDataService.formatWindSpeed(
        current['wind_speed_10m'] as num?,
      ),
      updatedAt: updatedAt.toLocal().toString().substring(0, 16),
    );
  }

  Future<void> _shareWeatherReport(Map<String, dynamic> current) async {
    final report = [
      'SirSir Travel Morocco - ${_tr('تقرير الطقس')}',
      '${_tr('المدينة')}: ${_cityName(city)}',
      '${_tr('درجة الحرارة')}: ${current['temperature_2m'] ?? '--'} °C',
      '${_tr('الحالة')}: ${_weatherName(current['weather_code'])}',
      '${_tr('الرياح')}: ${current['wind_speed_10m'] ?? '--'} km/h',
      '${_tr('الرطوبة')}: ${current['relative_humidity_2m'] ?? '--'}%',
      '${_tr('الأمطار')}: ${current['precipitation'] ?? '--'} mm',
      '${_tr('آخر تحديث')}: ${dataUpdatedAt?.toLocal() ?? DateTime.now().toLocal()}',
      '',
      _tr('معلومات الطقس إرشادية. تحقق من التنبيهات الرسمية المحلية قبل السفر.'),
    ].join('\n');
    try {
      await FileStorageService.saveAndShareText(
        fileName: 'sirsir-weather-${DateTime.now().millisecondsSinceEpoch}.txt',
        contents: report,
        subject: 'SirSir Travel Morocco - ${_tr('تقرير الطقس')}',
      );
    } catch (error) {
      _msg('${_tr('تعذر حفظ أو مشاركة التقرير')}: $error');
    }
  }

  void _msg(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}

  String _formatTide(dynamic tide) {
    if (tide is! Map<String, dynamic>) return _tr('غير متاح حالياً');
    final time = DateTime.tryParse(tide['time']?.toString() ?? '');
    if (time == null) return _tr('غير متاح حالياً');
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final dd = time.day.toString().padLeft(2, '0');
    final mo = time.month.toString().padLeft(2, '0');
    return '$hh:$mm • $dd/$mo';
  }

  String _weatherName(dynamic v){final c=(v as num?)?.toInt()??-1;if(c==0)return _tr('صحو');if(c<=3&&c>=1)return _tr('غائم');if(c==45||c==48)return _tr('ضباب');if(c>=51&&c<=67)return _tr('رذاذ أو أمطار');if(c>=71&&c<=86)return _tr('ثلوج');if(c>=95)return _tr('عواصف رعدية');return _tr('متغير');}
  String _advice(Map<String,dynamic> c){final w=(c['wind_speed_10m'] as num?)?.toDouble()??0;final rain=(c['precipitation'] as num?)?.toDouble()??0;final code=(c['weather_code'] as num?)?.toInt()??0;if(w>=55||code>=95)return _tr('تنبيه: قد تؤثر الظروف الجوية على السفر. راجع النشرات الرسمية.');if(w>=35||rain>=2||[61,63,65,80,81,82].contains(code))return _tr('الحذر مستحسن: تحقق من الطقس والطرق قبل الانطلاق.');return _tr('المؤشرات الجوية تبدو ملائمة مبدئياً؛ تابع تحديثات الطريق.');}
  IconData _weatherIcon(dynamic value) {
    final code = (value as num?)?.toInt() ?? -1;
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code <= 3 && code >= 1) return Icons.cloud_rounded;
    if (code == 45 || code == 48) return Icons.cloud;
    if (code >= 51 && code <= 67) return Icons.grain_rounded;
    if (code >= 71 && code <= 86) return Icons.ac_unit_rounded;
    if (code >= 95) return Icons.thunderstorm_rounded;
    return Icons.cloud_queue_rounded;
  }

  Widget _weatherMetric(IconData icon, String label, String value) {
    return Expanded(child: Row(children: [
      Icon(icon, color: const Color(0xFFFFD36A), size: 17),
      const SizedBox(width: 5),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 9)),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
      ])),
    ]));
  }

  String _compassDirection(dynamic degrees) {
    if (degrees is! num) return _tr('غير متاح');
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return directions[((degrees.toDouble() % 360) / 45).round() % 8];
  }

  Widget _seaWindMetric(dynamic speed, dynamic direction) {
    final hasDirection = direction is num;
    final directionLabel = hasDirection ? _compassDirection(direction) : _tr('غير متاح');
    final speedLabel = speed is num ? '${speed.toString()} km/h' : _tr('غير متاحة');
    return SizedBox(
      width: 132,
      child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: .24)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Transform.rotate(
          angle: hasDirection ? direction.toDouble() * math.pi / 180 : 0,
          child: Icon(hasDirection ? Icons.navigation_rounded : Icons.explore_outlined, color: const Color(0xFF58D7C8), size: 20),
        ),
        const SizedBox(width: 7),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_tr('الرياح'), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10)),
          Text('$speedLabel • $directionLabel', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
        ])),
      ]),
      ),
    );
  }

  int _initialHourlyIndex(dynamic rawTimes) {
    if (rawTimes is! List || rawTimes.isEmpty) return 0;
    final now = DateTime.now();
    final firstTime = DateTime.tryParse(rawTimes.first?.toString() ?? '');
    final lastTime = DateTime.tryParse(rawTimes.last?.toString() ?? '');
    if (firstTime == null || lastTime == null || now.isBefore(firstTime) || now.isAfter(lastTime)) return 0;
    var bestIndex = 0;
    var bestDistance = 1 << 62;
    for (var i = 0; i < rawTimes.length; i++) {
      final parsed = DateTime.tryParse(rawTimes[i]?.toString() ?? '');
      if (parsed == null) continue;
      final distance = parsed.difference(now).inMicroseconds.abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  dynamic _hourlyValue(Map<String, dynamic>? hourly, String key) {
    final values = hourly?[key];
    if (values is! List || selectedMarineHourIndex < 0 || selectedMarineHourIndex >= values.length) return null;
    return values[selectedMarineHourIndex];
  }

  dynamic _marineHourlyValue(Map<String, dynamic>? marineHourly, String key) {
    final weatherTimes = weather?['hourly'] is Map<String, dynamic>
        ? (weather!['hourly'] as Map<String, dynamic>)['time']
        : null;
    final marineTimes = marineHourly?['time'];
    final marineValues = marineHourly?[key];
    if (weatherTimes is! List || marineTimes is! List || marineValues is! List ||
        selectedMarineHourIndex < 0 || selectedMarineHourIndex >= weatherTimes.length ||
        marineTimes.length != marineValues.length) return null;
    final selectedTime = weatherTimes[selectedMarineHourIndex]?.toString();
    if (selectedTime == null) return null;
    final marineIndex = marineTimes.indexOf(selectedTime);
    if (marineIndex < 0 || marineIndex >= marineValues.length) return null;
    return marineValues[marineIndex];
  }

  String _selectedTimeLabel(dynamic rawTimes) {
    if (rawTimes is! List || selectedMarineHourIndex < 0 || selectedMarineHourIndex >= rawTimes.length) return _tr('غير متاح');
    final time = DateTime.tryParse(rawTimes[selectedMarineHourIndex]?.toString() ?? '');
    if (time == null) return _tr('غير متاح');
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')} • $hour:$minute';
  }

  Widget _buildMarineTimeline(dynamic rawTimes) {
    final times = rawTimes is List ? rawTimes.take(48).toList() : const <dynamic>[];
    if (times.isEmpty) return Text(_tr('غير متاح'), style: const TextStyle(color: Colors.white70));
    final maxIndex = times.length - 1;
    final selectedIndex = selectedMarineHourIndex.clamp(0, maxIndex);
    const labels = ['0h00', '6h00', '12h00', '18h00', '24h00', '30h00', '36h00', '42h00', '48h00'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('${_tr('الساعة المختارة')}: ${_selectedTimeLabel(times)}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
        Text('${selectedIndex + 1}/${times.length}', style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: const Color(0xFF58D7C8),
          inactiveTrackColor: const Color(0xFF456274),
          thumbColor: const Color(0xFFFFD36A),
          overlayColor: const Color(0x33FFD36A),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
          trackHeight: 4,
        ),
        child: Slider(
          key: const ValueKey('marine-hour-slider'),
          min: 0,
          max: maxIndex.toDouble(),
          divisions: maxIndex > 0 ? maxIndex : null,
          value: selectedIndex.toDouble(),
          label: _selectedTimeLabel(times),
          onChanged: maxIndex == 0 ? null : (value) => setState(() => selectedMarineHourIndex = value.round()),
        ),
      ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 4,
        children: labels.map((label) => Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 8),
        )).toList(),
      ),
    ]);
  }

  Widget _seaGlassMetric(String label, String value) {
    return SizedBox(
      width: 132,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white.withValues(alpha: .24)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10)),
          const SizedBox(height: 3),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context){
    final c=weather?['current'] as Map<String,dynamic>?;
    final d=weather?['daily'] as Map<String,dynamic>?;
    final t=prayer?['timings'] as Map<String,dynamic>?;
    final marineHourly = sea?['hourly'] as Map<String, dynamic>?;
    final weatherHourly = weather?['hourly'] as Map<String, dynamic>?;
    final hourlyTimes = weatherHourly?['time'];
    final selectedWaveHeight = _marineHourlyValue(marineHourly, 'wave_height');
    final selectedWaveDirection = _marineHourlyValue(marineHourly, 'wave_direction');
    final selectedWavePeriod = _marineHourlyValue(marineHourly, 'wave_period');
    final selectedSeaLevel = _marineHourlyValue(marineHourly, 'sea_level_height_msl');
    final selectedTemperature = _hourlyValue(weatherHourly, 'temperature_2m');
    final selectedPressure = _hourlyValue(weatherHourly, 'pressure_msl');
    final selectedHumidity = _hourlyValue(weatherHourly, 'relative_humidity_2m');
    final selectedWindSpeed = _hourlyValue(weatherHourly, 'wind_speed_10m');
    final selectedWindDirection = _hourlyValue(weatherHourly, 'wind_direction_10m');
    final tideExtremes = sea?['tide_extremes'] as Map<String, dynamic>?;
    final fishEstimate = tideExtremes?['fish_activity_estimate']?.toString();
    final fishActivityLabel = switch (fishEstimate) {
      'high' => _tr('مؤشر نشاط مرتفع (تقديري)'),
      'moderate' => _tr('مؤشر نشاط متوسط (تقديري)'),
      'low' => _tr('مؤشر نشاط منخفض (تقديري)'),
      _ => _tr('لا توجد بيانات موثوقة متاحة'),
    };
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          image: const DecorationImage(
            image: AssetImage('assets/images/destinations/oued-laou.webp'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Color(0xC9001724), BlendMode.darken),
          ),
          gradient: const LinearGradient(
            colors: [Color(0xCC10283A), Color(0xD9224B56)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: const Color(0xFF17243A).withValues(alpha: .16), blurRadius: 16, offset: const Offset(0, 7))],
        ),
        child: Column(children:[
        Row(mainAxisAlignment: MainAxisAlignment.end, children:[
          IconButton(tooltip: _tr('تحديث البيانات'), onPressed:loading||widget.useMockData?null:(){_loadCity(city);_loadNews();},icon:const Icon(Icons.refresh,color:Colors.white)),
        ]),
        Row(children:[
          Expanded(child:DropdownButton<String>(
            value:city,
            isExpanded:true,
            dropdownColor:Colors.white,
            underline:const SizedBox.shrink(),
            style:const TextStyle(color:Colors.white),
            selectedItemBuilder:(context)=>cities.keys.map((name)=>Align(
              alignment:AlignmentDirectional.centerStart,
              child:Text(_cityName(name),style:const TextStyle(color:Colors.white)),
            )).toList(),
            items:cities.keys.map((n)=>DropdownMenuItem(
              value:n,
              child:Text(_cityName(n),style:const TextStyle(color:Colors.black)),
            )).toList(),
            onChanged:loading||widget.useMockData?null:(v){if(v!=null)_loadCity(v);},
          )),
          OutlinedButton.icon(
            onPressed:loading||widget.useMockData?null:_gps,
            icon:const Icon(Icons.my_location),
            label:Text(_tr('موقعي')),
            style:OutlinedButton.styleFrom(foregroundColor:Colors.white),
          ),
        ]),
        Align(alignment:AlignmentDirectional.centerEnd,child:Text(location == 'المدينة المختارة' ? _tr(location) : location,style:const TextStyle(color:Colors.white70,fontSize:11))),
        if (dataUpdatedAt != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              usingCachedData
                  ? '${_tr('بيانات قديمة')} • ${_tr('آخر تحديث')}: ${dataUpdatedAt!.toLocal()}'
                  : '${_tr('آخر تحديث')}: ${dataUpdatedAt!.toLocal()}',
              style: TextStyle(
                color: usingCachedData ? Colors.orangeAccent : Colors.white70,
                fontSize: 10,
              ),
            ),
          ),
        const SizedBox(height:8),
        Container(height:34, margin: const EdgeInsets.only(top: 5), padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: const Color(0xFFD84332), borderRadius: BorderRadius.circular(10)), child: ClipRect(child:AnimatedBuilder(animation:ticker,builder:(context,_){
          final tickerText = headlines.isEmpty
              ? _tr('تنبيهات السفر • تحقق من الطقس قبل الانطلاق • راجع مواعيد النقل من المصادر الرسمية • تابع تحذيرات البحر المحلية')
              : headlines.map((item) => '${item.title} • ${item.source}').join('     |     ');
          return LayoutBuilder(builder:(context,b){
            final textDirection = widget.language == 'ar'
                ? TextDirection.rtl
                : TextDirection.ltr;
            final tickerStyle = const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            );
            final measuredText = TextPainter(
              text: TextSpan(text: tickerText, style: tickerStyle),
              textDirection: textDirection,
              maxLines: 1,
            )..layout();
            final textWidth = measuredText.width;
            final horizontalOffset = travelNewsTickerHorizontalOffset(
              isArabic: widget.language == 'ar',
              progress: ticker.value,
              textWidth: textWidth,
              screenWidth: b.maxWidth,
            );
            return Stack(clipBehavior: Clip.hardEdge, children:[
              Positioned(
                left: horizontalOffset,
                top: 0,
                width: textWidth,
                height: 34,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: headlines.isEmpty ? null : () async {
                    final first = headlines.first;
                    await launchUrl(Uri.parse(first.url), mode: LaunchMode.externalApplication);
                  },
                  child: Align(
                    alignment: Alignment.center,
                    child: Directionality(
                      textDirection: textDirection,
                      child: SizedBox(
                        width: textWidth,
                        child: Text(
                          tickerText,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          textAlign: TextAlign.start,
                          textDirection: textDirection,
                          style: tickerStyle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]);
          });
        }))),
        if (newsError != null)
          Container(
            key: const ValueKey('news-error-state'),
            margin: const EdgeInsets.only(top: 6, bottom: 8),
            padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 6, 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4DF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE7C77E)),
            ),
            child: Row(children: [
              const Icon(Icons.newspaper_outlined, color: Color(0xFF8A5A12), size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(newsError!, style: const TextStyle(color: Color(0xFF68450E), fontSize: 11))),
              TextButton(
                onPressed: newsLoading || widget.useMockData ? null : _loadNews,
                child: Text(_tr('إعادة المحاولة')),
              ),
            ]),
          ),
        if (c != null && !loading) ...[
          const Divider(color: Colors.white24, height: 24),
          Row(children: [
            Expanded(child: Text(_tr('الطقس الآن'), style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w800))),
            IconButton(tooltip: _tr('حفظ ومشاركة تقرير الطقس'), onPressed: () => _shareWeatherReport(c), icon: const Icon(Icons.share_outlined, color: Colors.white)),
          ]),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Icon(_weatherIcon(c['weather_code']), color: const Color(0xFFFFD36A), size: 52),
            const SizedBox(width: 10),
            Text('${(c['temperature_2m'] as num?)?.round() ?? '--'}°', style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w300, height: 1)),
            const SizedBox(width: 10),
            Expanded(child: Text(_weatherName(c['weather_code']), style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            _weatherMetric(Icons.air_rounded, _tr('الرياح'), '${c['wind_speed_10m'] ?? '--'} km/h'),
            _weatherMetric(Icons.water_drop_outlined, _tr('الرطوبة'), '${c['relative_humidity_2m'] ?? '--'}%'),
            _weatherMetric(Icons.grain_rounded, _tr('الأمطار'), '${c['precipitation'] ?? '--'} mm'),
          ]),
          const SizedBox(height: 12),
          Align(alignment: AlignmentDirectional.centerStart, child: Text(_advice(c), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
          const SizedBox(height: 5),
          Align(alignment: AlignmentDirectional.centerStart, child: Text(_tr('مؤشر إرشادي وليس تحذيراً رسمياً أو ضماناً لسلامة الطريق.'), style: const TextStyle(color: Colors.white60, fontSize: 10))),
        ],
      ]),
      ),
      if(loading)const Padding(padding:EdgeInsets.all(20),child:Center(child:CircularProgressIndicator())),
      if (error != null)
        Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 6, 7),
          decoration: BoxDecoration(color: const Color(0xFFFFF4DF), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE7C77E))),
          child: Row(children: [
            const Icon(Icons.cloud_off_outlined, color: Color(0xFF8A5A12), size: 19), const SizedBox(width: 8),
            Expanded(child: Text(error!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF68450E), fontSize: 11, height: 1.25))),
            IconButton(tooltip: _tr('تحديث البيانات'), visualDensity: VisualDensity.compact, constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              onPressed: loading || widget.useMockData ? null : () { final coordinates = cities[city]; if (coordinates != null) { _load(coordinates[0], coordinates[1], city); _loadNews(); } },
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF087E78), size: 20)),
          ]),
        ),
      if(c!=null&&!loading)...[
        if(d!=null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 12),
            child: Row(children: [
              const Icon(Icons.calendar_month_rounded, color: Color(0xFF087E78)),
              const SizedBox(width: 8),
              Expanded(child: Text(_tr('توقعات خمسة أيام'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
            ]),
          ),
          Container(
            height: 168,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFFE7F1F0), Color(0xFFD9E8EA), Color(0xFFF1E9E4)],
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(children: [
                ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: (d['time'] as List).length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final date = DateTime.tryParse((d['time'] as List)[i].toString());
                final day = date == null ? '--' : '${date.day}/${date.month}';
                final min = (d['temperature_2m_min'] as List)[i];
                final max = (d['temperature_2m_max'] as List)[i];
                final rain = (d['precipitation_probability_max'] as List)[i];
                final wind = (d['wind_speed_10m_max'] as List)[i];
                return Container(
                  width: 126,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FCFB),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF087E78).withValues(alpha: .30)),
                  ),
                  child: Stack(children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: .20,
                          child: SvgPicture.asset(
                            'assets/images/destinations/morocco_map.svg',
                            key: ValueKey('forecast-morocco-map-$i'),
                            fit: BoxFit.contain,
                            alignment: Alignment.center,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(child: IgnorePointer(child: DecoratedBox(
                      decoration: BoxDecoration(gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [Colors.white.withValues(alpha: .32), Colors.white.withValues(alpha: .72)],
                      )),
                    ))),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(day, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    Icon(_weatherIcon((d['weather_code'] as List)[i]), color: const Color(0xFF087E78), size: 30),
                    Text('$min°  /  $max°', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.water_drop, size: 12, color: Colors.blue),
                            Text(' $rain%', style: const TextStyle(fontSize: 10)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.air, size: 12, color: Colors.blueGrey),
                            Text(' $wind', style: const TextStyle(fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                      ]),
                    ),
                  ]),
                );
              },
            ),
          ])),
        ),
        ],
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF071827),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF2A5368)),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF071827), Color(0xFF142C40), Color(0xFF0B202D)]),
            boxShadow: [BoxShadow(color: const Color(0xFF071827).withValues(alpha: .22), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.waves_rounded, color: Color(0xFFFFD36A)),
              const SizedBox(width: 8),
              Expanded(child: Text(_tr('حالة البحر'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17))),
              Text(_tr('مؤشرات بحرية'), style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ]),
            const SizedBox(height: 12),
            if (marineHourly == null || marineHourly['time'] is! List || (marineHourly['time'] as List).isEmpty) ...[
              Row(children: [
                Icon(marineLoading ? Icons.sync_rounded : Icons.cloud_off_rounded, color: const Color(0xFFFFD36A)),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  marineLoading
                      ? _tr('جارٍ تحميل بيانات البحر')
                      : marineUnavailable
                      ? _tr('تعذر تحميل بيانات البحر. أعد المحاولة.')
                      : _tr('بيانات البحر غير متاحة مؤقتاً'),
                  key: const ValueKey('marine-unavailable-message'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                )),
                if (marineLoading)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  IconButton(
                    tooltip: _tr('إعادة المحاولة'),
                    onPressed: loading || widget.useMockData ? null : () => _loadCity(city),
                    icon: const Icon(Icons.refresh_rounded, color: Color(0xFF58D7C8)),
                  ),
              ]),
              const SizedBox(height: 8),
              _buildMarineTimeline(hourlyTimes),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _seaGlassMetric(_tr('درجة الحرارة'), selectedTemperature is num ? '$selectedTemperature °C' : _tr('غير متاحة')),
                _seaGlassMetric(_tr('الضغط'), selectedPressure is num ? '$selectedPressure hPa' : _tr('غير متاح')),
                _seaGlassMetric(_tr('الرطوبة'), selectedHumidity is num ? '$selectedHumidity%' : _tr('غير متاحة')),
                _seaWindMetric(selectedWindSpeed, selectedWindDirection),
              ]),
            ] else ...[
              Center(child: SizedBox(width: 188, height: 188, child: Stack(alignment: Alignment.center, children: [
                CustomPaint(size: const Size.square(188), painter: SeaStateGaugePainter(progress: selectedWaveHeight is num ? (selectedWaveHeight.toDouble() / 4).clamp(0.0, 1.0).toDouble() : 0)),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.waves_rounded, color: Color(0xFF58D7C8), size: 22),
                  const SizedBox(height: 3),
                  Text(
                    selectedWaveHeight is num ? '${selectedWaveHeight.toStringAsFixed(1)} m' : _tr('غير متاح'),
                    key: const ValueKey('marine-wave-height'),
                    style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900),
                  ),
                  Text(_tr('ارتفاع الموج'), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ]),
              ]))),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _seaGlassMetric(_tr('درجة الحرارة'), selectedTemperature is num ? '$selectedTemperature °C' : _tr('غير متاحة')),
                _seaGlassMetric(_tr('الضغط'), selectedPressure is num ? '$selectedPressure hPa' : _tr('غير متاح')),
                _seaGlassMetric(_tr('الرطوبة'), selectedHumidity is num ? '$selectedHumidity%' : _tr('غير متاحة')),
                _seaWindMetric(selectedWindSpeed, selectedWindDirection),
                _seaGlassMetric(_tr('اتجاه الموج'), selectedWaveDirection is num ? _compassDirection(selectedWaveDirection) : _tr('غير متاح')),
                _seaGlassMetric(_tr('فترة الموج'), selectedWavePeriod is num ? '$selectedWavePeriod s' : _tr('غير متاحة')),
                _seaGlassMetric(_tr('مستوى سطح البحر'), selectedSeaLevel is num ? '${selectedSeaLevel.toStringAsFixed(2)} m' : _tr('غير متاح')),
              ]),
              const SizedBox(height: 14),
              _buildMarineTimeline(hourlyTimes),
            ],
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _seaGlassMetric(_tr('أعلى مستوى متوقع'), _formatTide(tideExtremes?['high']))),
              const SizedBox(width: 8),
              Expanded(child: _seaGlassMetric(_tr('أدنى مستوى متوقع'), _formatTide(tideExtremes?['low']))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.set_meal_rounded, color: Color(0xFFFFD36A), size: 19),
              const SizedBox(width: 8),
              Expanded(child: Text('${_tr('مؤشر تقديري')}: $fishActivityLabel', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 5),
            Text(_tr('المؤشر مبني على مستوى البحر المتوقع فقط، وليس قياساً فعلياً للأسماك أو ضماناً لظروف الصيد.'), style: const TextStyle(color: Colors.white60, fontSize: 10)),
            Text(_tr('ليست بديلاً عن تحذيرات الموانئ أو تعليمات السلامة والإنقاذ.'), style: const TextStyle(color: Colors.white60, fontSize: 10)),
          ]),
        ),
        Container(
          margin: const EdgeInsets.only(top: 12, bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF172B43),
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xF008172B), Color(0xEE172B43), Color(0xF0082630)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: Stack(children: [
            Positioned.fill(child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: Image.asset('assets/images/destinations/kaaba.jpg', fit: BoxFit.cover)),
                Expanded(child: Image.asset('assets/images/destinations/kaaba_2.jpg', fit: BoxFit.cover)),
              ],
            )),
            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xB8000000), Color(0xD9000000)]),
            ))),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.mosque_rounded, color: Color(0xFFE6C47A), size: 24),
              const SizedBox(width: 9),
              Expanded(child: Text(_tr('مواقيت الصلاة'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17))),
              Text(_cityName(city), style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
            const SizedBox(height: 16),
            if(t!=null) Row(
              children: ['Fajr','Dhuhr','Asr','Maghrib','Isha'].map((k) {
                final labels = {'Fajr':_tr('الفجر'),'Dhuhr':_tr('الظهر'),'Asr':_tr('العصر'),'Maghrib':_tr('المغرب'),'Isha':_tr('العشاء')};
                final icons = {'Fajr':Icons.wb_twilight_rounded,'Dhuhr':Icons.wb_sunny_rounded,'Asr':Icons.wb_sunny_rounded,'Maghrib':Icons.wb_twilight,'Isha':Icons.nights_stay_rounded};
                return Expanded(child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 3),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .09), borderRadius: BorderRadius.circular(14)),
                  child: Column(children: [
                    Icon(icons[k], color: const Color(0xFFE6C47A), size: 17),
                    const SizedBox(height: 7),
                    Text(labels[k]!, style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    FittedBox(fit: BoxFit.scaleDown, child: Text((t[k] ?? '--').toString().split(' ').first, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900))),
                  ]),
                ));
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(_tr('طريقة الحساب عامة؛ يُرجى مطابقتها مع التوقيت المحلي المعتمد.'), style: const TextStyle(color: Colors.white60, fontSize: 10)),
          ]),
          ]),
        ),
      ],
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(color: const Color(0xFFF1F6F5), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFD5E5E1))),
        child: Text(_tr('مصادر متابعة: الأرصاد المغربية • ONCF • CTM. البيانات تتحدث عند فتح الصفحة أو الضغط على تحديث.'), style: const TextStyle(color: Color(0xFF52656A), fontSize: 10, height: 1.35), textAlign: TextAlign.center),
      ),
    ]);
  }
}
