/// Shared source of truth for the six SONARGES Road to 2030 stadium projects.
class Stadium {
  final String name;
  final String city;

  /// Display text remains explicit when no capacity has been officially verified.
  final String capacity;
  final String description;

  /// Programme/nomination state; independent from physical readiness.
  final String status;

  /// Physical readiness state, based only on the cited source.
  final String operationalStatus;

  /// Officially sourced target capacity, in spectators. Null means unverified.
  final int? targetCapacity;

  /// Date on which this record was checked against its source.
  final DateTime? lastVerified;

  /// Primary official source for programme membership and project status.
  final String? sourceUrl;

  const Stadium({
    required this.name,
    required this.city,
    required this.capacity,
    required this.description,
    this.status = 'candidate',
    this.operationalStatus = 'verification_pending',
    this.targetCapacity,
    this.lastVerified,
    this.sourceUrl,
  });

  String get nominationStatusLabel => switch (status) {
        'candidate' => 'مرشح ضمن برنامج تأهيل SONARGES',
        'confirmed' => 'مؤكد',
        'rejected' => 'مستبعد',
        _ => 'قيد التحقق',
      };

  String get operationalStatusLabel => switch (operationalStatus) {
        'ready' => 'جاهز',
        'operational' => 'قيد التشغيل',
        'under_construction' => 'قيد الإنشاء',
        'renovation' => 'قيد التجديد',
        'planned' => 'مخطط',
        _ => 'قيد التحقق',
      };
}

const _validStadiumStatuses = <String>{
  'candidate',
  'confirmed',
  'rejected',
};

const _validOperationalStatuses = <String>{
  'ready',
  'operational',
  'under_construction',
  'renovation',
  'planned',
  'verification_pending',
};

/// Returns data-integrity errors without inventing missing capacities or dates.
List<String> validateStadiumData(
  List<Stadium> entries, {
  required DateTime now,
}) {
  final errors = <String>[];
  final names = <String>{};

  for (final stadium in entries) {
    if (!names.add(stadium.name)) {
      errors.add('Duplicate stadium name: ${stadium.name}');
    }
    if (!_validStadiumStatuses.contains(stadium.status)) {
      errors.add('Invalid nomination status for ${stadium.name}');
    }
    if (!_validOperationalStatuses.contains(stadium.operationalStatus)) {
      errors.add('Invalid operational status for ${stadium.name}');
    }
    if (stadium.targetCapacity != null && stadium.targetCapacity! <= 0) {
      errors.add('Target capacity must be positive for ${stadium.name}');
    }
    if (stadium.status == 'candidate' &&
        (stadium.sourceUrl == null || stadium.sourceUrl!.isEmpty)) {
      errors.add('Candidate stadium requires a source URL: ${stadium.name}');
    }
    if (stadium.status == 'candidate' && stadium.lastVerified == null) {
      errors.add('Candidate stadium requires a verification date: ${stadium.name}');
    }
    if (stadium.targetCapacity != null && stadium.lastVerified == null) {
      errors.add('Target capacity requires a verification date: ${stadium.name}');
    }
    if (stadium.status == 'confirmed' && stadium.lastVerified == null) {
      errors.add('Confirmed nomination requires a verification date: ${stadium.name}');
    }
    if (stadium.operationalStatus == 'ready' &&
        stadium.targetCapacity == null) {
      errors.add('Ready stadium requires a verified target capacity: ${stadium.name}');
    }
    if (stadium.lastVerified != null &&
        stadium.lastVerified!.isAfter(now)) {
      errors.add('Last-verified date is in the future for ${stadium.name}');
    }
  }

  return errors;
}

const _sonargesRoadTo2030 = 'https://www.sonarges.ma/horizon-2030/';

final List<Stadium> stadiums = [
  Stadium(
    name: 'ملعب الحسن الثاني الكبير',
    city: 'بن سليمان',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'مشروع ملعب جديد في إقليم بن سليمان ضمن برنامج SONARGES للطريق إلى 2030.',
    status: 'candidate',
    operationalStatus: 'under_construction',
    lastVerified: DateTime(2026, 12, 7),
    sourceUrl: 'https://www.cg.gov.ma/fr/node/11479',
  ),
  Stadium(
    name: 'ملعب الأمير مولاي عبد الله',
    city: 'الرباط',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'مركب رياضي بالرباط ضمن برنامج تحديث البنية الرياضية للطريق إلى 2030.',
    lastVerified: DateTime(2026, 12, 7),
    sourceUrl: _sonargesRoadTo2030,
  ),
  Stadium(
    name: 'الملعب الكبير لمراكش',
    city: 'مراكش',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب مراكش ضمن برنامج SONARGES لتحديث الملاعب وفق المعايير الدولية.',
    lastVerified: DateTime(2026, 12, 7),
    sourceUrl: _sonargesRoadTo2030,
  ),
  Stadium(
    name: 'الملعب الكبير لطنجة',
    city: 'طنجة',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب طنجة ضمن برنامج SONARGES لتحديث الملاعب وفق المعايير الدولية.',
    lastVerified: DateTime(2026, 12, 7),
    sourceUrl: _sonargesRoadTo2030,
  ),
  Stadium(
    name: 'الملعب الكبير لأكادير',
    city: 'أكادير',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب أكادير ضمن برنامج SONARGES لتحديث الملاعب وفق المعايير الدولية.',
    lastVerified: DateTime(2026, 12, 7),
    sourceUrl: _sonargesRoadTo2030,
  ),
  Stadium(
    name: 'المركب الرياضي بفاس',
    city: 'فاس',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'المركب الرياضي بفاس ضمن برنامج SONARGES للتحديث والتشغيل.',
    lastVerified: DateTime(2026, 12, 7),
    sourceUrl: _sonargesRoadTo2030,
  ),
];
