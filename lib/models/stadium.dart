/// Shared source of truth for the Moroccan stadium guide and the 2030 visitor hub.
class Stadium {
  final String name;
  final String city;
  final String capacity;
  final String description;

  /// FIFA/hosting nomination state; independent from the venue's physical state.
  final String status;

  /// Physical readiness state. Unknown values remain explicitly pending verification.
  final String operationalStatus;

  /// Officially sourced target capacity, in spectators. Null means not verified.
  final int? targetCapacity;

  /// Date on which the source data was last checked; null means not yet verified.
  final DateTime? lastVerified;

  const Stadium({
    required this.name,
    required this.city,
    required this.capacity,
    required this.description,
    this.status = 'candidate',
    this.operationalStatus = 'verification_pending',
    this.targetCapacity,
    this.lastVerified,
  });

  String get nominationStatusLabel => switch (status) {
        'candidate' => 'مرشح',
        'confirmed' => 'مؤكد',
        'rejected' => 'مرفوض',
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

const List<Stadium> stadiums = [
  Stadium(
    name: 'ملعب ابن بطوطة',
    city: 'طنجة',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب كبير بمدينة طنجة، يحتضن مباريات كرة القدم.',
  ),
  Stadium(
    name: 'مركب محمد الخامس',
    city: 'الدار البيضاء',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'من أشهر الملاعب المغربية في مدينة الدار البيضاء.',
  ),
  Stadium(
    name: 'ملعب الأمير مولاي عبد الله',
    city: 'الرباط',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب رياضي رئيسي بالعاصمة الرباط.',
  ),
  Stadium(
    name: 'الملعب الكبير لمراكش',
    city: 'مراكش',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب رياضي بمدينة مراكش.',
  ),
  Stadium(
    name: 'ملعب أدرار',
    city: 'أكادير',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب رياضي بمدينة أكادير.',
  ),
  Stadium(
    name: 'المركب الرياضي بفاس',
    city: 'فاس',
    capacity: 'قيد التحقق من المصدر الرسمي',
    description: 'ملعب رياضي بمدينة فاس.',
  ),
];
