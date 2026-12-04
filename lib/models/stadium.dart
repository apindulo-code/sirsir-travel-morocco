/// Shared source of truth for the Moroccan stadium guide and the 2030 visitor hub.
class Stadium {
  final String name;
  final String city;
  final String capacity;
  final String description;

  const Stadium({
    required this.name,
    required this.city,
    required this.capacity,
    required this.description,
  });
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
