/// "5 أسئلة"، "سؤال واحد"، "سؤالان"...
String questionsLabel(int n) {
  if (n == 1) return 'سؤال واحد';
  if (n == 2) return 'سؤالان';
  if (n >= 3 && n <= 10) return '$n أسئلة';
  return '$n سؤالاً';
}

/// "10 درجات"، "درجة واحدة"، "درجتان"...
String marksLabel(int m) {
  if (m == 1) return 'درجة واحدة';
  if (m == 2) return 'درجتان';
  if (m >= 3 && m <= 10) return '$m درجات';
  return '$m درجة';
}

String friendlyDate(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'أمس';
  return '${d.day}/${d.month}/${d.year}';
}

int _idCounter = 0;

String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';
