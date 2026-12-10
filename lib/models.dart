import 'util.dart';

/// نوع السؤال.
enum QType { mcq, trueFalse, fillBlank, explain, problem }

const List<QType> kDefaultTypes = [
  QType.mcq,
  QType.trueFalse,
  QType.fillBlank,
  QType.explain,
  QType.problem,
];

extension QTypeX on QType {
  String get label {
    switch (this) {
      case QType.mcq:
        return 'اختيار من متعدد';
      case QType.trueFalse:
        return 'صح أو خطأ';
      case QType.fillBlank:
        return 'أكمل الفراغ';
      case QType.explain:
        return 'علّل / اشرح';
      case QType.problem:
        return 'مسألة';
    }
  }

  /// نص التعليمات الذي يظهر في ترويسة السؤال داخل الورقة.
  String instruction(int count) {
    switch (this) {
      case QType.mcq:
        return 'اختر الإجابة الصحيحة لكل مما يأتي:';
      case QType.trueFalse:
        return 'ضع كلمة (صح) أو (خطأ) أمام كل عبارة:';
      case QType.fillBlank:
        return 'أكمل الفراغات الآتية:';
      case QType.explain:
        return 'علّل ما يأتي:';
      case QType.problem:
        return count > 1 ? 'حلّ المسائل الآتية:' : 'حلّ المسألة الآتية:';
    }
  }
}

enum Difficulty { easy, medium, hard }

extension DifficultyX on Difficulty {
  String get label {
    switch (this) {
      case Difficulty.easy:
        return 'سهل';
      case Difficulty.medium:
        return 'متوسط';
      case Difficulty.hard:
        return 'صعب';
    }
  }
}

/// سؤال محفوظ في بنك الأسئلة.
class Question {
  Question({
    required this.id,
    required this.text,
    required this.type,
    required this.subject,
    this.options = const [],
    this.correct = 0,
    this.answer = '',
    this.difficulty = Difficulty.medium,
    this.chapter = 1,
  });

  final String id;
  String text;
  QType type;
  String subject;

  /// خيارات الاختيار من متعدد.
  List<String> options;

  /// رقم الخيار الصحيح (للاختيار من متعدد فقط).
  int correct;

  /// الإجابة النموذجية لبقية الأنواع ("صح" أو "خطأ" لسؤال الصح والخطأ).
  String answer;
  Difficulty difficulty;
  int chapter;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'type': type.name,
        'subject': subject,
        'options': options,
        'correct': correct,
        'answer': answer,
        'difficulty': difficulty.name,
        'chapter': chapter,
      };

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'] as String,
        text: j['text'] as String,
        type: QType.values.byName(j['type'] as String),
        subject: (j['subject'] as String?) ?? '',
        options: List<String>.from((j['options'] as List?) ?? const []),
        correct: (j['correct'] as int?) ?? 0,
        answer: (j['answer'] as String?) ?? '',
        difficulty: Difficulty.values
            .byName((j['difficulty'] as String?) ?? Difficulty.medium.name),
        chapter: (j['chapter'] as int?) ?? 1,
      );
}

/// توزيع الدرجة الكلية على الأسئلة (الباقي يذهب للأسئلة الأولى).
List<int> distributeMarks(int total, int count) {
  if (count <= 0) return [];
  final base = total ~/ count;
  final rem = total % count;
  return List<int>.generate(count, (i) => i < rem ? base + 1 : base);
}

/// ورقة امتحان: بياناتها وأسئلتها المختارة.
class ExamDraft {
  ExamDraft({
    required this.id,
    this.ministry = 'وزارة التربية',
    this.directorate = '',
    this.school = '',
    this.subject = 'الرياضيات',
    this.grade = 'الثالث متوسط',
    this.kind = 'شهري',
    this.customTitle = '',
    this.totalMarks = 50,
    this.minutes = 60,
    this.autoMarks = true,
    List<QType>? types,
    List<int>? marks,
    List<List<Question>>? picked,
    this.twoModels = true,
    this.withAnswers = true,
    DateTime? createdAt,
  })  : types = types ?? List<QType>.of(kDefaultTypes),
        marks = marks ??
            distributeMarks(totalMarks, (types ?? kDefaultTypes).length),
        picked = picked ??
            List<List<Question>>.generate(
                (types ?? kDefaultTypes).length, (_) => <Question>[]),
        createdAt = createdAt ?? DateTime.now();

  final String id;
  final DateTime createdAt;
  String ministry;
  String directorate;
  String school;
  String subject;
  String grade;
  String kind;
  String customTitle;
  int totalMarks;
  int minutes;
  bool autoMarks;
  List<QType> types;
  List<int> marks;
  List<List<Question>> picked;
  bool twoModels;
  bool withAnswers;

  int get count => types.length;

  String get titleText {
    if (customTitle.trim().isNotEmpty) return customTitle.trim();
    switch (kind) {
      case 'يومي':
        return 'اختبار يومي';
      case 'نصف السنة':
        return 'امتحان نصف السنة';
      case 'نهائي':
        return 'الامتحان النهائي';
      default:
        return 'امتحان شهري';
    }
  }

  void redistribute() {
    if (autoMarks) {
      marks = distributeMarks(totalMarks, count);
    } else {
      marks = List<int>.generate(count, (i) => i < marks.length ? marks[i] : 0);
    }
  }

  void setCount(int n) {
    final target = n.clamp(1, 15).toInt();
    while (types.length < target) {
      types.add(kDefaultTypes[types.length % kDefaultTypes.length]);
      picked.add(<Question>[]);
    }
    while (types.length > target) {
      types.removeLast();
      picked.removeLast();
    }
    redistribute();
  }

  void setType(int i, QType t) {
    if (types[i] != t) {
      types[i] = t;
      picked[i] = <Question>[];
    }
  }

  /// حذف الأسئلة التي لم تُختر لها فقرات.
  void removeEmptySections() {
    for (var i = count - 1; i >= 0; i--) {
      if (picked[i].isEmpty) {
        types.removeAt(i);
        picked.removeAt(i);
        if (i < marks.length) marks.removeAt(i);
      }
    }
    if (autoMarks) {
      marks = distributeMarks(totalMarks, count);
    } else {
      totalMarks = marks.fold<int>(0, (a, b) => a + b);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ministry': ministry,
        'directorate': directorate,
        'school': school,
        'subject': subject,
        'grade': grade,
        'kind': kind,
        'customTitle': customTitle,
        'totalMarks': totalMarks,
        'minutes': minutes,
        'autoMarks': autoMarks,
        'types': types.map((t) => t.name).toList(),
        'marks': marks,
        'picked': picked
            .map((s) => s.map((q) => q.toJson()).toList())
            .toList(),
        'twoModels': twoModels,
        'withAnswers': withAnswers,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ExamDraft.fromJson(Map<String, dynamic> j) {
    final types = (j['types'] as List)
        .map((e) => QType.values.byName(e as String))
        .toList();
    return ExamDraft(
      id: (j['id'] as String?) ?? newId(),
      ministry: (j['ministry'] as String?) ?? 'وزارة التربية',
      directorate: (j['directorate'] as String?) ?? '',
      school: (j['school'] as String?) ?? '',
      subject: (j['subject'] as String?) ?? '',
      grade: (j['grade'] as String?) ?? '',
      kind: (j['kind'] as String?) ?? 'شهري',
      customTitle: (j['customTitle'] as String?) ?? '',
      totalMarks: (j['totalMarks'] as int?) ?? 50,
      minutes: (j['minutes'] as int?) ?? 60,
      autoMarks: (j['autoMarks'] as bool?) ?? true,
      types: types,
      marks: List<int>.from(j['marks'] as List),
      picked: (j['picked'] as List)
          .map((s) => (s as List)
              .map((q) => Question.fromJson(q as Map<String, dynamic>))
              .toList())
          .toList(),
      twoModels: (j['twoModels'] as bool?) ?? true,
      withAnswers: (j['withAnswers'] as bool?) ?? true,
      createdAt: DateTime.tryParse((j['createdAt'] as String?) ?? ''),
    );
  }
}
