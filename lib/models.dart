import 'util.dart';

/// نوع السؤال.
enum QType { mcq, trueFalse, fillBlank, explain, problem, free }

const List<QType> kDefaultTypes = [
  QType.mcq,
  QType.trueFalse,
  QType.fillBlank,
  QType.mcq,
  QType.trueFalse,
];

/// الأنواع التي تظهر في قائمة الاختيار (كلها، والسؤال الحر في آخرها).
const List<QType> kPickableTypes = [
  QType.mcq,
  QType.trueFalse,
  QType.fillBlank,
  QType.explain,
  QType.problem,
  QType.free,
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
      case QType.free:
        return 'نص / سؤال حر (بدون ترقيم)';
    }
  }

  String get labelEn {
    switch (this) {
      case QType.mcq:
        return 'Multiple choice';
      case QType.trueFalse:
        return 'True or false';
      case QType.fillBlank:
        return 'Fill in the blanks';
      case QType.explain:
        return 'Explain';
      case QType.problem:
        return 'Problem';
      case QType.free:
        return 'Free form';
    }
  }

  String instructionEn(int count) {
    switch (this) {
      case QType.mcq:
        return 'Choose the correct answer:';
      case QType.trueFalse:
        return 'Write (True) or (False):';
      case QType.fillBlank:
        return 'Fill in the blanks:';
      case QType.explain:
        return 'Explain the following:';
      case QType.problem:
        return count > 1 ? 'Solve the following problems:' : 'Solve the following problem:';
      case QType.free:
        return '';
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
      case QType.free:
        return '';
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
    this.image,
    this.table,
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

  /// صورة مرفقة بالسؤال (base64) أو null.
  String? image;

  /// جدول مرفق: الصف الأول رؤوس الأعمدة، والخلية الفارغة يملؤها الطالب.
  List<List<String>>? table;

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
        if (image != null) 'image': image,
        if (table != null) 'table': table,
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
        image: j['image'] as String?,
        table: j['table'] is List
            ? (j['table'] as List)
                .map((r) => List<String>.from(r as List))
                .toList()
            : null,
      );
}

/// توزيع الدرجة الكلية على الأسئلة (الباقي يذهب للأسئلة الأولى).
List<int> distributeMarks(int total, int count) {
  if (count <= 0) return [];
  final base = total ~/ count;
  final rem = total % count;
  return List<int>.generate(count, (i) => i < rem ? base + 1 : base);
}

const List<String> kBranchLetters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];

/// حرف الفرع: أ، ب، ج...
String branchLetter(int i) => kBranchLetters[i % kBranchLetters.length];

/// فرع داخل سؤال الامتحان: له نوعه ودرجته وفقراته.
class Branch {
  Branch(
      {required this.type,
      this.marks = 0,
      List<Question>? picked,
      this.instruction = '',
      this.words = '',
      this.lines})
      : picked = picked ?? <Question>[];

  QType type;
  int marks;

  /// صيغة الفرع التي يكتبها المدرس (مثل: Do as required: [5 Only]). فارغة = الصيغة الافتراضية.
  String instruction;

  /// كلمات الإسقاط التي تظهر فوق فقرات الفرع (تفصلها فاصلة).
  String words;

  /// عدد أسطر الإجابة تحت كل فقرة. null = حسب نوع السؤال.
  int? lines;

  int get lineCount =>
      lines ?? (type == QType.explain ? 1 : (type == QType.problem ? 3 : 0));
  List<Question> picked;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'marks': marks,
        'picked': picked.map((q) => q.toJson()).toList(),
        'instruction': instruction,
        'words': words,
        if (lines != null) 'lines': lines,
      };

  factory Branch.fromJson(Map<String, dynamic> j) => Branch(
        type: QType.values.byName(j['type'] as String),
        marks: (j['marks'] as int?) ?? 0,
        instruction: (j['instruction'] as String?) ?? '',
        words: (j['words'] as String?) ?? '',
        lines: j['lines'] as int?,
        picked: ((j['picked'] as List?) ?? const [])
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList(),
      );
}

/// سؤال في الورقة (س1، س2...). له فرع واحد أو عدة فروع (أ، ب، ج).
class ExamQuestion {
  ExamQuestion({List<Branch>? branches, this.title = ''})
      : branches = branches ?? <Branch>[Branch(type: QType.mcq)];

  List<Branch> branches;

  /// عنوان السؤال الذي يكتبه المدرس (مثل: Grammar).
  String title;

  /// درجة السؤال = مجموع درجات فروعه.
  int get marks => branches.fold<int>(0, (a, b) => a + b.marks);
  bool get hasBranches => branches.length > 1;
  int get pickedCount => branches.fold<int>(0, (a, b) => a + b.picked.length);

  Map<String, dynamic> toJson() =>
      {'title': title, 'branches': branches.map((b) => b.toJson()).toList()};

  factory ExamQuestion.fromJson(Map<String, dynamic> j) => ExamQuestion(
        title: (j['title'] as String?) ?? '',
        branches: ((j['branches'] as List?) ?? const [])
            .map((b) => Branch.fromJson(b as Map<String, dynamic>))
            .toList(),
      );
}

/// خطوة تعبئة: فرع واحد داخل سؤال واحد.
class FillStep {
  const FillStep(this.q, this.b);
  final int q;
  final int b;
}

/// خيارات ترويسة الورقة: ما يظهر منها وحجمها. كل جزء اختياري.
class HeaderOptions {
  HeaderOptions();

  static const labels = ['صغير', 'متوسط', 'كبير'];

  /// إظهار الترويسة كاملة.
  bool show = true;

  /// حجم خط الترويسة: 0 صغير، 1 متوسط، 2 كبير.
  int scale = 1;
  bool ministry = true;
  bool directorate = true;
  bool school = true;

  /// شعار يرفعه المدرس من جهازه.
  bool logo = true;

  /// عنوان الامتحان (مثل: امتحان شهري).
  bool title = true;
  bool subject = true;
  bool grade = true;
  bool time = true;
  bool marks = true;
  bool studentName = true;
  bool section = true;
  bool date = true;

  /// جملة "أجب عن جميع الأسئلة".
  bool instruction = true;

  /// أسماء أسفل الورقة (مدرس المادة ومدير المدرسة).
  bool teacher = true;
  bool year = true;
  bool principal = true;

  /// نص الملاحظة التي تظهر أسفل الترويسة (يكتبها المدرس).
  String note = defaultNote;
  static const defaultNote = 'أجب عن جميع الأسئلة الآتية.';

  Map<String, dynamic> toJson() => {
        'show': show,
        'scale': scale,
        'ministry': ministry,
        'directorate': directorate,
        'school': school,
        'logo': logo,
        'title': title,
        'subject': subject,
        'grade': grade,
        'time': time,
        'marks': marks,
        'studentName': studentName,
        'section': section,
        'date': date,
        'instruction': instruction,
        'note': note,
        'teacher': teacher,
        'year': year,
        'principal': principal,
      };

  factory HeaderOptions.fromJson(Map<String, dynamic> j) {
    final h = HeaderOptions();
    // الإصدارات القديمة كان فيها مفتاح واحد لسطر الطالب كاملاً.
    final legacyStudent = j['studentLine'] as bool?;
    h.show = (j['show'] as bool?) ?? true;
    h.scale = ((j['scale'] as int?) ?? 1).clamp(0, 2).toInt();
    h.ministry = (j['ministry'] as bool?) ?? true;
    h.directorate = (j['directorate'] as bool?) ?? true;
    h.school = (j['school'] as bool?) ?? true;
    h.logo = (j['logo'] as bool?) ?? true;
    h.title = (j['title'] as bool?) ?? true;
    h.subject = (j['subject'] as bool?) ?? true;
    h.grade = (j['grade'] as bool?) ?? true;
    h.time = (j['time'] as bool?) ?? true;
    h.marks = (j['marks'] as bool?) ?? true;
    h.studentName = (j['studentName'] as bool?) ?? legacyStudent ?? true;
    h.section = (j['section'] as bool?) ?? legacyStudent ?? true;
    h.date = (j['date'] as bool?) ?? legacyStudent ?? true;
    h.instruction = (j['instruction'] as bool?) ?? true;
    h.year = (j['year'] as bool?) ?? true;
    h.teacher = (j['teacher'] as bool?) ?? true;
    h.principal = (j['principal'] as bool?) ?? true;
    h.note = (j['note'] as String?) ?? HeaderOptions.defaultNote;
    return h;
  }
}

/// ورقة امتحان: بياناتها وأسئلتها وفروعها.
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
    List<ExamQuestion>? questions,
    HeaderOptions? header,
    this.twoModels = true,
    this.withAnswers = true,
    this.lang = 'ar',
    this.model = 'A',
    this.answerOnPaper = true,
    this.fitOnePage = false,
    String? year,
    this.teacherName = '',
    this.principalName = '',
    DateTime? createdAt,
  })  : year = year ?? defaultYear(),
        questions = questions ?? _defaultQuestions(),
        header = header ?? HeaderOptions(),
        createdAt = createdAt ?? DateTime.now() {
    if (questions == null) autoDistribute();
  }

  /// السنة الدراسية الحالية: من أيلول، مثل 2026-2027.
  static String defaultYear() {
    final n = DateTime.now();
    final s = n.month >= 9 ? n.year : n.year - 1;
    return '$s-${s + 1}';
  }

  static String _fullDirectorate(String v) {
    final t = v.trim();
    if (t.isEmpty || t.startsWith('مديرية')) return t;
    return 'مديرية $t';
  }

  static List<ExamQuestion> _defaultQuestions() => kDefaultTypes
      .map((t) => ExamQuestion(branches: [Branch(type: t)]))
      .toList();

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
  List<ExamQuestion> questions;
  HeaderOptions header;
  bool twoModels;
  bool withAnswers;

  /// لغة الورقة: ar (عربي، من اليمين) أو en (إنكليزي، من اليسار).
  String lang;

  /// النموذج المطبوع عند اختيار نموذج واحد: A أو B.
  String model;

  /// هل يجيب الطالب على ورقة الأسئلة نفسها؟ (أسطر وفراغات) أم على ورقة منفصلة.
  bool answerOnPaper;

  /// يصغّر الخط والتباعد تلقائياً ليتسع الامتحان في صفحة A4 واحدة.
  bool fitOnePage;

  /// السنة الدراسية (مثل 2026-2027).
  String year;
  String teacherName;
  String principalName;

  bool get isEn => lang == 'en';

  int get count => questions.length;
  int get pickedCount =>
      questions.fold<int>(0, (a, q) => a + q.pickedCount);

  /// كل الفروع بالترتيب، لتعبئتها واحداً واحداً.
  List<FillStep> get steps => [
        for (var qi = 0; qi < questions.length; qi++)
          for (var bi = 0; bi < questions[qi].branches.length; bi++)
            FillStep(qi, bi),
      ];

  String stepLabel(FillStep s) {
    final q = questions[s.q];
    return q.hasBranches
        ? 'السؤال ${s.q + 1} (الفرع ${branchLetter(s.b)})'
        : 'السؤال ${s.q + 1}';
  }

  String get titleText {
    if (customTitle.trim().isNotEmpty) return customTitle.trim();
    switch (kind) {
      case 'يومي':
        return 'اختبار يومي';
      case 'ملزمة':
        return 'ملزمة';
      case 'نصف السنة':
        return 'امتحان نصف السنة';
      case 'نهائي':
        return 'الامتحان النهائي';
      default:
        return 'امتحان شهري';
    }
  }

  /// يوزّع الدرجة الكلية على الأسئلة، ثم درجة كل سؤال على فروعه.
  void autoDistribute() {
    final qm = distributeMarks(totalMarks, questions.length);
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      final bm = distributeMarks(qm[i], q.branches.length);
      for (var b = 0; b < q.branches.length; b++) {
        q.branches[b].marks = bm[b];
      }
    }
  }

  /// في التوزيع اليدوي: الدرجة الكلية = مجموع درجات الفروع.
  void syncTotal() {
    totalMarks = questions.fold<int>(0, (a, q) => a + q.marks);
  }

  void redistribute() {
    if (autoMarks) {
      autoDistribute();
    } else {
      syncTotal();
    }
  }

  void setCount(int n) {
    final target = n.clamp(1, 15).toInt();
    while (questions.length < target) {
      questions.add(ExamQuestion(branches: [
        Branch(type: kDefaultTypes[questions.length % kDefaultTypes.length]),
      ]));
    }
    while (questions.length > target) {
      questions.removeLast();
    }
    redistribute();
  }

  void setBranchCount(int qi, int n) {
    final q = questions[qi];
    final target = n.clamp(1, 6).toInt();
    while (q.branches.length < target) {
      final last = q.branches.last.type;
      final next = kPickableTypes[(kPickableTypes.indexOf(last) + 1) % kPickableTypes.length];
      q.branches.add(Branch(type: next));
    }
    while (q.branches.length > target) {
      q.branches.removeLast();
    }
    redistribute();
  }

  void removeBranch(int qi, int bi) {
    final q = questions[qi];
    if (q.branches.length <= 1) return;
    q.branches.removeAt(bi);
    redistribute();
  }

  void setBranchType(int qi, int bi, QType t) {
    final b = questions[qi].branches[bi];
    if (b.type != t) {
      b.type = t;
      b.lines = null;
      b.picked = <Question>[];
    }
  }

  /// حذف الفروع التي لم تُختر لها فقرات، وحذف الأسئلة التي لم يبقَ فيها فرع.
  void removeEmptyBranches() {
    for (var qi = questions.length - 1; qi >= 0; qi--) {
      final q = questions[qi];
      q.branches.removeWhere((b) => b.picked.isEmpty);
      if (q.branches.isEmpty) questions.removeAt(qi);
    }
    redistribute();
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
        'questions': questions.map((q) => q.toJson()).toList(),
        'header': header.toJson(),
        'twoModels': twoModels,
        'withAnswers': withAnswers,
        'lang': lang,
        'model': model,
        'answerOnPaper': answerOnPaper,
        'fitOnePage': fitOnePage,
        'year': year,
        'teacherName': teacherName,
        'principalName': principalName,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ExamDraft.fromJson(Map<String, dynamic> j) {
    List<ExamQuestion> qs;
    if (j['questions'] is List) {
      qs = (j['questions'] as List)
          .map((e) => ExamQuestion.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      // صيغة الإصدار الأول: نوع ودرجة وفقرات لكل سؤال، بدون فروع.
      final types = ((j['types'] as List?) ?? const [])
          .map((e) => QType.values.byName(e as String))
          .toList();
      final marks = List<int>.from((j['marks'] as List?) ?? const []);
      final picked = (j['picked'] as List?) ?? const [];
      qs = [
        for (var i = 0; i < types.length; i++)
          ExamQuestion(branches: [
            Branch(
              type: types[i],
              marks: i < marks.length ? marks[i] : 0,
              picked: i < picked.length
                  ? (picked[i] as List)
                      .map((q) => Question.fromJson(q as Map<String, dynamic>))
                      .toList()
                  : <Question>[],
            ),
          ]),
      ];
    }
    if (qs.isEmpty) qs = [ExamQuestion()];
    for (final q in qs) {
      if (q.branches.isEmpty) q.branches.add(Branch(type: QType.mcq));
    }
    return ExamDraft(
      id: (j['id'] as String?) ?? newId(),
      ministry: (j['ministry'] as String?) ?? 'وزارة التربية',
      directorate: _fullDirectorate((j['directorate'] as String?) ?? ''),
      school: (j['school'] as String?) ?? '',
      subject: (j['subject'] as String?) ?? '',
      grade: (j['grade'] as String?) ?? '',
      kind: (j['kind'] as String?) ?? 'شهري',
      customTitle: (j['customTitle'] as String?) ?? '',
      totalMarks: (j['totalMarks'] as int?) ?? 50,
      minutes: (j['minutes'] as int?) ?? 60,
      autoMarks: (j['autoMarks'] as bool?) ?? true,
      questions: qs,
      header: j['header'] is Map
          ? HeaderOptions.fromJson(
              Map<String, dynamic>.from(j['header'] as Map))
          : null,
      twoModels: (j['twoModels'] as bool?) ?? true,
      withAnswers: (j['withAnswers'] as bool?) ?? true,
      lang: (j['lang'] as String?) ?? 'ar',
      model: (j['model'] as String?) == 'B' ? 'B' : 'A',
      answerOnPaper: (j['answerOnPaper'] as bool?) ?? true,
      fitOnePage: (j['fitOnePage'] as bool?) ?? false,
      year: j['year'] as String?,
      teacherName: (j['teacherName'] as String?) ?? '',
      principalName: (j['principalName'] as String?) ?? '',
      createdAt: DateTime.tryParse((j['createdAt'] as String?) ?? ''),
    );
  }
}
